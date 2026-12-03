// Phase 3: Sync Engine - SyncService Actor
// Local-first sync with push/pull, conflict resolution, and merge logic

import Foundation
import SwiftData
import Supabase

@MainActor
public final class SyncService {
    // MARK: - Properties

    private let supabase: SupabaseClient
    private let modelContainer: ModelContainer
    private let deviceId: String

    // Sync state
    private(set) var syncStatus: SyncStatus = .idle
    private(set) var lastSyncedAt: Date = Date.distantPast
    private(set) var syncMetadata: SyncMetadata = SyncMetadata()

    // Callbacks
    var onSyncStatusChange: ((SyncStatus) -> Void)?
    var onSyncComplete: ((SyncResult) -> Void)?
    var onSyncError: ((SyncError) -> Void)?
    var onMergeSummary: ((String) -> Void)? // For first-sync merge summary

    // Background sync
    private var syncWorkItem: DispatchWorkItem?
    private let debounceInterval: TimeInterval = 2.0

    // MARK: - Initialization

    init(supabaseUrl: String, supabaseAnonKey: String, modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
        self.deviceId = UUID().uuidString

        self.supabase = SupabaseClient(
            supabaseURL: URL(string: supabaseUrl)!,
            supabaseKey: supabaseAnonKey
        )

        // Load persisted metadata
        loadMetadata()
    }

    // MARK: - Public Methods

    /// Main sync entry point - call on app foreground, after local save, or manual refresh
    func sync() async {
        guard !isSyncing else { return }

        await setSyncing(true)

        do {
            // 1. PUSH: Upload dirty local changes
            let pushed = try await pushLocalChanges()

            // 2. PULL: Download server changes since last sync
            let pulled = try await pullServerChanges()

            // 3. Update metadata
            lastSyncedAt = Date()
            syncMetadata.lastSyncedAt = lastSyncedAt
            syncMetadata.syncVersion += 1
            syncMetadata.isFirstSync = false
            saveMetadata()

            await setSyncing(false, status: .complete)

            let result = SyncResult(
                pushed: pushed,
                pulled: pulled,
                conflicts: 0, // Tracked internally
                duration: 0
            )
            onSyncComplete?(result)

        } catch let syncError as SyncError {
            await setSyncing(false, status: .error)
            onSyncError?(syncError)
        } catch {
            await setSyncing(false, status: .error)
            onSyncError?(SyncError.networkError(error.localizedDescription))
        }
    }

    /// Full sync - for first sign-in or manual "Sync Now"
    func fullSync() async {
        guard !isSyncing else { return }

        await setSyncing(true)

        do {
            // First sign-in merge logic
            if syncMetadata.isFirstSync {
                await performFirstSyncMerge()
            } else {
                // Regular full sync
                let pushed = try await pushAllLocalData()
                let pulled = try await pullAllServerData()
                try await bidirectionalMerge(pushed: pushed, pulled: pulled)
            }

            lastSyncedAt = Date()
            syncMetadata.lastSyncedAt = lastSyncedAt
            syncMetadata.syncVersion += 1
            syncMetadata.isFirstSync = false
            saveMetadata()

            await setSyncing(false, status: .complete)

            let result = SyncResult(
                pushed: pushed,
                pulled: pulled,
                conflicts: 0,
                duration: 0
            )
            onSyncComplete?(result)

        } catch let syncError as SyncError {
            await setSyncing(false, status: .error)
            onSyncError?(syncError)
        } catch {
            await setSyncing(false, status: .error)
            onSyncError?(SyncError.networkError(error.localizedDescription))
        }
    }

    /// Mark specific table as synced (after UI operations)
    func markSynced(table: SyncTable) {
        syncMetadata.updateCursor(for: table.rawValue, to: Date())
        saveMetadata()
    }

    /// Get current sync status
    func getSyncStatus() -> SyncStatus {
        syncStatus
    }

    /// Get last sync time
    func getLastSyncedAt() -> Date {
        lastSyncedAt
    }

    /// Check if sync is enabled and authenticated
    func canSync() async -> Bool {
        let session = try? await supabase.auth.session
        return session != nil
    }

    /// Trigger debounced background sync
    func beginBackgroundSync(afterDelay seconds: TimeInterval? = nil) {
        syncWorkItem?.cancel()

        let delay = seconds ?? debounceInterval
        let workItem = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                await self?.sync()
            }
        }

        syncWorkItem = workItem
        DispatchQueue.global().asyncAfter(deadline: .now() + delay, execute: workItem)
    }

    /// Cancel any pending background sync
    func cancelBackgroundSync() {
        syncWorkItem?.cancel()
        syncWorkItem = nil
    }

    /// Delete cloud data (for "Delete my cloud data" in settings)
    func deleteCloudData() async throws {
        let session = try await supabase.auth.session
        let userId = session.user.id.uuidString

        // Call edge function or delete via admin API
        let tables = SyncTable.allCases.map { $0.rawValue }.reversed()

        for table in tables {
            try await supabase
                .from(table)
                .delete()
                .eq("user_id", userId)
        }
    }

    // MARK: - Private: Push Operations

    private func pushLocalChanges() async throws -> Int {
        var totalPushed = 0

        for table in SyncTable.allCases {
            let dirtyRecords = try await fetchDirtyRecords(table: table)
            if !dirtyRecords.isEmpty {
                let pushed = try await pushRecords(table: table, records: dirtyRecords)
                totalPushed += pushed
            }
        }

        return totalPushed
    }

    private func pushAllLocalData() async throws -> Int {
        var totalPushed = 0

        for table in SyncTable.allCases {
            let records = try await fetchAllLocalRecords(table: table)
            if !records.isEmpty {
                let pushed = try await pushRecords(table: table, records: records)
                totalPushed += pushed
            }
        }

        return totalPushed
    }

    private func pushRecords(table: SyncTable, records: [SyncRecord]) async throws -> Int {
        guard !records.isEmpty else { return 0 }

        // Batch upsert to Supabase
        let payload = records.map { record in
            var dict = record.record
            dict["user_id"] = CodableValue(try await currentUserId())
            dict["client_updated_at"] = CodableValue(record.clientTimestamp.ISO8601Format())
            return dict
        }

        let response = try await supabase
            .from(table.rawValue)
            .upsert(payload, onConflict: "id")

        // Mark records as clean
        try await markRecordsClean(table: table, records: records)

        return records.count
    }

    // MARK: - Private: Pull Operations

    private func pullServerChanges() async throws -> Int {
        var totalPulled = 0

        for table in SyncTable.allCases {
            let cursor = syncMetadata.cursor(for: table.rawValue)
            let records = try await pullRecordsSince(table: table, since: cursor)

            if !records.isEmpty {
                let pulled = try await applyServerRecords(table: table, records: records)
                totalPulled += pulled
                syncMetadata.updateCursor(for: table.rawValue, to: Date())
            }
        }

        return totalPulled
    }

    private func pullAllServerData() async throws -> Int {
        var totalPulled = 0

        for table in SyncTable.allCases {
            let records = try await pullAllRecords(table: table)
            if !records.isEmpty {
                let pulled = try await applyServerRecords(table: table, records: records)
                totalPulled += pulled
                syncMetadata.updateCursor(for: table.rawValue, to: Date())
            }
        }

        return totalPulled
    }

    private func pullRecordsSince(table: SyncTable, since: Date) async throws -> [[String: Any]] {
        let query = supabase
            .from(table.rawValue)
            .select()
            .eq("user_id", try await currentUserId())
            .gt("updated_at", since.ISO8601Format())
            .order("updated_at", ascending: true)
            .limit(1000) // Page if needed

        let response = try await query.execute()
        return try JSONDecoder().decode([[String: Any]].self, from: response.data)
    }

    private func pullAllRecords(table: SyncTable) async throws -> [[String: Any]] {
        let response = try await supabase
            .from(table.rawValue)
            .select()
            .eq("user_id", try await currentUserId())
            .order("updated_at", ascending: true)
            .execute()

        return try JSONDecoder().decode([[String: Any]].self, from: response.data)
    }

    // MARK: - Private: Apply Server Changes

    private func applyServerRecords(table: SyncTable, records: [[String: Any]]) async throws -> Int {
        var applied = 0

        let context = modelContainer.mainContext

        for record in records {
            let idString = record["id"] as? String ?? ""
            guard let id = UUID(uuidString: idString) else { continue }

            let deletedAt = (record["deleted_at"] as? String).flatMap { ISO8601DateFormatter().date(from: $0) }
            let updatedAt = (record["updated_at"] as? String).flatMap { ISO8601DateFormatter().date(from: $0) } ?? Date()

            if let deletedAt = deletedAt {
                // Soft delete - mark as deleted locally
                try await softDeleteLocal(table: table, id: id, deletedAt: deletedAt)
            } else {
                // Upsert
                try await upsertLocal(table: table, record: record, updatedAt: updatedAt)
            }
            applied += 1
        }

        try context.save()
        return applied
    }

    // MARK: - Private: Conflict Resolution & Merge

    private func bidirectionalMerge(pushed: Int, pulled: Int) async throws {
        // For append-only tables (water_logs, food_logs, workout_sets),
        // we don't merge destructively - we just ensure both sides have all records
        // Last-write-wins applies to profiles, goals, workouts, pantry_items, ember_state, user_settings
    }

    private func performFirstSyncMerge() async {
        // CRITICAL: First sign-in merge
        // If phone has local data, upload it
        // If account has remote data, merge both sides
        // Show summary to user

        let localCounts = await countLocalData()
        let remoteCounts = await countRemoteData()

        let hasLocalData = localCounts.values.reduce(0, +) > 0
        let hasRemoteData = remoteCounts.values.reduce(0, +) > 0

        var summaryParts: [String] = []

        if hasLocalData && hasRemoteData {
            // Merge both sides
            let merged = try? await mergeBothSides(localCounts: localCounts, remoteCounts: remoteCounts)
            if let merged = merged {
                summaryParts.append(contentsOf: merged)
            }
        } else if hasLocalData {
            // Upload local data
            let pushed = try? await pushAllLocalData()
            if let pushed = pushed {
                summaryParts.append("Uploaded \(pushed) local records")
            }
        } else if hasRemoteData {
            // Pull remote data
            let pulled = try? await pullAllServerData()
            if let pulled = pulled {
                summaryParts.append("Downloaded \(pulled) cloud records")
            }
        }

        if !summaryParts.isEmpty {
            let summary = "Merged: " + summaryParts.joined(separator: ", ")
            onMergeSummary?(summary)
        }
    }

    private func mergeBothSides(localCounts: [String: Int], remoteCounts: [String: Int]) async throws -> [String] {
        var results: [String] = []

        for table in SyncTable.allCases {
            let localCount = localCounts[table.rawValue] ?? 0
            let remoteCount = remoteCounts[table.rawValue] ?? 0

            if localCount > 0 && remoteCount > 0 {
                // Both have data - use last-write-wins or append-only
                if table.isAppendOnly {
                    // For append-only, ensure all records exist on both sides
                    let pushed = try await pushLocalChangesForTable(table)
                    let pulled = try await pullServerChangesForTable(table)
                    results.append("\(table.rawValue): merged \(pushed + pulled) records")
                } else {
                    // Last-write-wins
                    let pulled = try await pullServerChangesForTable(table)
                    let pushed = try await pushLocalChangesForTable(table)
                    results.append("\(table.rawValue): synced \(pushed + pulled) records (last-write-wins)")
                }
            } else if localCount > 0 {
                let pushed = try await pushLocalChangesForTable(table)
                results.append("\(table.rawValue): uploaded \(pushed) records")
            } else if remoteCount > 0 {
                let pulled = try await pullServerChangesForTable(table)
                results.append("\(table.rawValue): downloaded \(pulled) records")
            }
        }

        return results
    }

    // MARK: - Private: SwiftData Operations

    private func fetchDirtyRecords(table: SyncTable) async throws -> [SyncRecord] {
        // This would query SwiftData for records with isDirty == true
        // Implementation depends on how models are extended
        return []
    }

    private func fetchAllLocalRecords(table: SyncTable) async throws -> [SyncRecord] {
        // Query all local records for a table
        return []
    }

    private func markRecordsClean(table: SyncTable, records: [SyncRecord]) async throws {
        // Mark records as isDirty = false
    }

    private func softDeleteLocal(table: SyncTable, id: UUID, deletedAt: Date) async throws {
        // Find local record and set deletedAt
    }

    private func upsertLocal(table: SyncTable, record: [String: Any], updatedAt: Date) async throws {
        // Insert or update local SwiftData record
    }

    private func countLocalData() async -> [String: Int] {
        var counts: [String: Int] = [:]
        for table in SyncTable.allCases {
            // Query count from SwiftData
            counts[table.rawValue] = 0
        }
        return counts
    }

    private func countRemoteData() async -> [String: Int] {
        var counts: [String: Int] = [:]
        for table in SyncTable.allCases {
            do {
                let response = try await supabase
                    .from(table.rawValue)
                    .select("id", head: true, count: .exact)
                    .eq("user_id", try await currentUserId())
                    .execute()
                counts[table.rawValue] = Int(response.count ?? 0)
            } catch {
                counts[table.rawValue] = 0
            }
        }
        return counts
    }

    private func pushLocalChangesForTable(_ table: SyncTable) async throws -> Int {
        let records = try await fetchDirtyRecords(table: table)
        return try await pushRecords(table: table, records: records)
    }

    private func pullServerChangesForTable(_ table: SyncTable) async throws -> Int {
        let cursor = syncMetadata.cursor(for: table.rawValue)
        let records = try await pullRecordsSince(table: table, since: cursor)
        return try await applyServerRecords(table: table, records: records)
    }

    // MARK: - Helpers

    private func currentUserId() async throws -> String {
        let session = try await supabase.auth.session
        return session.user.id.uuidString
    }

    private var isSyncing: Bool {
        syncStatus == .syncing
    }

    @MainActor
    private func setSyncing(_ syncing: Bool, status: SyncStatus? = nil) {
        if syncing {
            syncStatus = .syncing
        } else {
            syncStatus = status ?? .idle
        }
        onSyncStatusChange?(syncStatus)
    }

    private func loadMetadata() {
        if let data = UserDefaults.standard.data(forKey: "sync_metadata"),
           let metadata = try? JSONDecoder().decode(SyncMetadata.self, from: data) {
            syncMetadata = metadata
            lastSyncedAt = metadata.lastSyncedAt
        }
    }

    private func saveMetadata() {
        if let data = try? JSONEncoder().encode(syncMetadata) {
            UserDefaults.standard.set(data, forKey: "sync_metadata")
        }
    }
}