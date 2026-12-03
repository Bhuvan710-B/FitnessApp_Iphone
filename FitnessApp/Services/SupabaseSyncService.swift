//
//  SupabaseSyncService.swift
//  FitnessApp
//
//  Generated for Supabase + SwiftData offline-first sync integration
//  Uses @supabase/supabase-swift SPM package
//

import Foundation
import Supabase
import SwiftData

// MARK: - Sync Status
@MainActor
enum SyncStatus: String, Codable, Equatable {
    case upToDate = "upToDate"
    case syncing = "syncing"
    case complete = "complete"
    case error = "error"
    case offline = "offline"

    var iconName: String {
        switch self {
        case .upToDate: return "checkmark.circle.fill"
        case .syncing: return "arrow.clockwise.circle.fill"
        case .complete: return "checkmark.seal.fill"
        case .error: return "exclamationmark.triangle.fill"
        case .offline: return "wifi.slash"
        }
    }
}

// MARK: - Sync Metadata
struct SyncMetadata: Codable {
    var lastSyncedAt: Date
    var syncVersion: Int
    var deviceId: String
    var isFirstSync: Bool
}

// MARK: - SupabaseSyncService
@MainActor
final class SupabaseSyncService {

    // MARK: - Properties
    private let supabase: SupabaseClient
    private let modelContainer: ModelContainer
    private var currentDeviceId: String
    private(set) var syncStatus: SyncStatus = .offline
    private(set) var lastSyncedAt: Date = Date.distantPast
    private var isSyncing: Bool = false
    private var syncWorkItem: DispatchWorkItem?

    // Error handling
    var onSyncError: ((SyncError) -> Void)?
    var onSyncComplete: ((SyncMetadata) -> Void)?

    // MARK: - Initialization

    init(supabaseUrl: String, supabaseKey: String, modelContainer: ModelContainer) {
        self.modelContainer = modelContainer
        self.currentDeviceId = UUID().uuidString

        self.supabase = SupabaseClient(
            supabaseUrl: supabaseUrl,
            anonKey: supabaseKey
        )
    }

    // MARK: - Public Methods

    /// Start sync - can be called on app foreground, after sign-in, or after local saves
    func sync() async {
        guard !isSyncing else { return }

        isSyncing = true
        syncStatus = .syncing

        do {
            // 1. Fetch delta changes from Supabase since last sync
            let serverChanges = try await fetchServerChanges()

            // 2. Apply server changes to local SwiftData context
            try await applyServerChanges(serverChanges)

            // 3. Fetch updated local state and upload changes
            let localChanges = try await uploadLocalChanges()

            // 4. Apply local changes to server (merge)
            try await applyLocalChanges(localChanges)

            // 5. Update sync metadata
            lastSyncedAt = Date()
            syncStatus = .complete

            // Notify delegate
            let metadata = SyncMetadata(
                lastSyncedAt: lastSyncedAt,
                syncVersion: (UserDefaults.standard.value(forKey: "syncVersion") as? Int) ?? 1,
                deviceId: currentDeviceId,
                isFirstSync: false
            )
            UserDefaults.standard.set(metadata.syncVersion + 1, forKey: "syncVersion")
            onSyncComplete?(metadata)

        } catch {
            syncStatus = .error
            let syncError = SyncError(
                message: error.localizedDescription,
                code: "SYNC_ERROR"
            )
            onSyncError?(syncError)
        }

        isSyncing = false
    }

    /// Full sync - upload all local data and download all server data
    func fullSync() async {
        isSyncing = true
        syncStatus = .syncing

        do {
            // Upload all local managed objects
            let localChanges = try await uploadAllLocalData()

            // Download all server data
            let serverChanges = try await downloadAllServerData()

            // Apply bidirectional merge
            try await bidirectionalMerge(local: localChanges, server: serverChanges)

            // Update sync metadata
            lastSyncedAt = Date()
            syncStatus = .complete

            let metadata = SyncMetadata(
                lastSyncedAt: lastSyncedAt,
                syncVersion: (UserDefaults.standard.value(forKey: "syncVersion") as? Int) ?? 1,
                deviceId: currentDeviceId,
                isFirstSync: false
            )
            UserDefaults.standard.set(metadata.syncVersion + 1, forKey: "syncVersion")
            onSyncComplete?(metadata)

        } catch {
            syncStatus = .error
            let syncError = SyncError(
                message: error.localizedDescription,
                code: "FULL_SYNC_ERROR"
            )
            onSyncError?(syncError)
        }

        isSyncing = false
    }

    /// Mark specific data as synced (after UI operations)
    func markSynced() {
        lastSyncedAt = Date()
        syncStatus = .upToDate
    }

    /// Get current sync status
    func getSyncStatus() -> SyncStatus {
        return syncStatus
    }

    // MARK: - Background Sync Triggers

    /// Begin debounced background sync after local saves
    func beginBackgroundSync(afterDelay seconds: Double = 2.0) {
        syncWorkItem?.cancel()

        let workItem = DispatchWorkItem { [weak self] in
            Task { @MainActor in
                await self?.sync()
            }
        }

        syncWorkItem = workItem
        DispatchQueue.global().asyncAfter(deadline: .now() + seconds, execute: workItem)
    }

    /// Sign in with Apple and sync
    func signInWithApple(idToken: String, nonce: String) async {
        // Sign in with Apple via Supabase
        try await supabase.auth.signInWithIdToken(
            .init(
                provider: .apple,
                token: idToken,
                nonce: nonce
            )
        )

        // Ensure profile exists and sync
        await sync()

        // Update UI state
        lastSyncedAt = Date()
        syncStatus = .upToDate
    }

    /// Sign out and clear local state
    func signOut() async {
        do {
            // Clear local sync metadata
            UserDefaults.standard.removeObject(forKey: "syncVersion")
            lastSyncedAt = Date.distantPast
            syncStatus = .offline

            // Sign out from Supabase
            try await supabase.auth.signOut()
        } catch {
            syncStatus = .error
            onSyncError?(SyncError(
                message: error.localizedDescription,
                code: "SIGN_OUT_ERROR"
            ))
        }
    }

    /// Delete account (requires re-auth)
    func deleteAccount(password: String? = nil, confirm: Bool = true) async {
        guard confirm else {
            onSyncError?(SyncError(message: "Account deletion cancelled", code: "CANCELLED"))
            return
        }

        // For password-based deletion, we'd need to re-auth first
        // Using the edge function approach
        let (data, error) = try await supabase.rpc(
            "delete_account",
            params: ["password": password ?? "", "confirm": true]
        )

        if let error = error {
            onSyncError?(SyncError(message: error, code: "DELETE_ACCOUNT_ERROR"))
            return
        }

        // Sign out after deletion
        try await supabase.auth.signOut()
        lastSyncedAt = Date.distantPast
        syncStatus = .offline
    }
}

// MARK: - Sync Error
struct SyncError: Error, LocalizedError, Codable {
    let message: String
    let code: String
    var errorDescription: String? { message }

    static var sample: SyncError {
        SyncError(message: "Network error during sync", code: "NETWORK_ERROR")
    }
}

// MARK: - Helper Extensions
private extension SupabaseClient {
    func rpc(_ function: String, params: [String: Any] = [:]) async throws -> Any {
        // RPC call implementation
        // This would use the Edge Functions we created
        // For now, delegate to the edge function HTTP calls
        guard let url = URL(string: "https://\(supabaseUrl)/functions/v1/\(function)") else {
            throw NSError(domain: "Supabase", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.addValue("Bearer \(supabase.currentUser?.id.uuidString ?? "")", forHTTPHeaderField: "Authorization")
        request.addValue("application/json", forHTTPHeaderField: "Content-Type")

        // Add params as JSON body
        request.httpBody = try? JSONSerialization.data(withJSONObject: params)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw NSError(domain: "Supabase", code: -1, userInfo: [NSLocalizedDescriptionKey: "HTTP error"])
        }

        return try JSONSerialization.jsonObject(with: data)
    }
}