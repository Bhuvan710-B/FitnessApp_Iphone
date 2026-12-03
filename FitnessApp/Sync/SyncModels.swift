// Phase 3: Sync Engine - Core Models
// SwiftData model extensions for sync support

import Foundation
import SwiftData

// MARK: - Syncable Protocol

protocol Syncable: AnyObject, Sendable {
    var id: UUID { get set }
    var updatedAt: Date { get set }
    var deletedAt: Date? { get set }
    var isDirty: Bool { get set }
    var clientUpdatedAt: Date { get set }
}

// MARK: - Sync Metadata

struct SyncMetadata: Codable, Sendable {
    var lastSyncedAt: Date = Date.distantPast
    var syncVersion: Int = 1
    var deviceId: String = UUID().uuidString
    var isFirstSync: Bool = true
    var perTableCursors: [String: Date] = [:]

    mutating func updateCursor(for table: String, to date: Date) {
        perTableCursors[table] = date
    }

    func cursor(for table: String) -> Date {
        perTableCursors[table] ?? Date.distantPast
    }
}

// MARK: - Sync Status

enum SyncStatus: String, Codable, Equatable, Sendable {
    case idle = "idle"
    case syncing = "syncing"
    case complete = "complete"
    case error = "error"
    case offline = "offline"

    var iconName: String {
        switch self {
        case .idle: return "circle"
        case .syncing: return "arrow.clockwise.circle.fill"
        case .complete: return "checkmark.seal.fill"
        case .error: return "exclamationmark.triangle.fill"
        case .offline: return "wifi.slash"
        }
    }
}

// MARK: - Sync Error

enum SyncError: Error, LocalizedError, Sendable {
    case networkError(String)
    case authenticationRequired
    case conflictResolutionFailed
    case invalidData(String)
    case serverError(Int, String)
    case cancelled

    var errorDescription: String? {
        switch self {
        case .networkError(let msg): return "Network error: \(msg)"
        case .authenticationRequired: return "Please sign in to sync"
        case .conflictResolutionFailed: return "Failed to resolve sync conflicts"
        case .invalidData(let msg): return "Invalid data: \(msg)"
        case .serverError(let code, let msg): return "Server error (\(code)): \(msg)"
        case .cancelled: return "Sync cancelled"
        }
    }
}

// MARK: - Sync Result

struct SyncResult: Sendable {
    let pushed: Int
    let pulled: Int
    let conflicts: Int
    let duration: TimeInterval
    let timestamp: Date = Date()
}

// MARK: - Conflict Resolution Strategy

enum ConflictStrategy: Sendable {
    case lastWriteWins
    case serverWins
    case clientWins
    case mergeAppendOnly  // For water_logs, food_logs, workout_sets
}

// MARK: - Syncable Record (for batched operations)

struct SyncRecord: Codable, Sendable {
    let tableName: String
    let operation: Operation
    let record: [String: CodableValue]
    let clientTimestamp: Date

    enum Operation: String, Codable, Sendable {
        case insert
        case update
        case delete  // Soft delete via deletedAt
    }
}

// Helper for Codable dictionary values (using JSON-serializable wrapper)
struct CodableValue: Codable, Sendable {
    private let _string: String
    private let _number: Double?
    private let _bool: Bool?
    private let _array: [CodableValue]?
    private let _object: [String: CodableValue]?
    private let _null: Bool

    init(_ value: Any) {
        if value is NSNull {
            _string = ""; _number = nil; _bool = nil; _array = nil; _object = nil; _null = true
        } else if let bool = value as? Bool {
            _string = ""; _number = nil; _bool = bool; _array = nil; _object = nil; _null = false
        } else if let int = value as? Int {
            _string = ""; _number = Double(int); _bool = nil; _array = nil; _object = nil; _null = false
        } else if let double = value as? Double {
            _string = ""; _number = double; _bool = nil; _array = nil; _object = nil; _null = false
        } else if let string = value as? String {
            _string = string; _number = nil; _bool = nil; _array = nil; _object = nil; _null = false
        } else if let array = value as? [Any] {
            _string = ""; _number = nil; _bool = nil; _array = array.map(CodableValue.init); _object = nil; _null = false
        } else if let dict = value as? [String: Any] {
            _string = ""; _number = nil; _bool = nil; _array = nil; _object = dict.mapValues(CodableValue.init); _null = false
        } else {
            _string = ""; _number = nil; _bool = nil; _array = nil; _object = nil; _null = true
        }
    }

    var value: Any {
        if _null { return NSNull() }
        if let bool = _bool { return bool }
        if let number = _number { return number }
        if !_string.isEmpty { return _string }
        if let array = _array { return array.map { $0.value } }
        if let object = _object { return object.mapValues { $0.value } }
        return NSNull()
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let bool = try? container.decode(Bool.self) {
            _string = ""; _number = nil; _bool = bool; _array = nil; _object = nil; _null = false
        } else if let number = try? container.decode(Double.self) {
            _string = ""; _number = number; _bool = nil; _array = nil; _object = nil; _null = false
        } else if let string = try? container.decode(String.self) {
            _string = string; _number = nil; _bool = nil; _array = nil; _object = nil; _null = false
        } else if let array = try? container.decode([CodableValue].self) {
            _string = ""; _number = nil; _bool = nil; _array = array; _object = nil; _null = false
        } else if let dict = try? container.decode([String: CodableValue].self) {
            _string = ""; _number = nil; _bool = nil; _array = nil; _object = dict; _null = false
        } else {
            _string = ""; _number = nil; _bool = nil; _array = nil; _object = nil; _null = true
        }
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        if _null { try container.encodeNil() }
        else if let bool = _bool { try container.encode(bool) }
        else if let number = _number { try container.encode(number) }
        else if !_string.isEmpty { try container.encode(_string) }
        else if let array = _array { try container.encode(array) }
        else if let object = _object { try container.encode(object) }
        else { try container.encodeNil() }
    }
}

// MARK: - Table Names

enum SyncTable: String, CaseIterable, Sendable {
    case profiles = "profiles"
    case goals = "goals"
    case workouts = "workouts"
    case workoutSets = "workout_sets"
    case waterLogs = "water_logs"
    case foodLogs = "food_logs"
    case pantryItems = "pantry_items"
    case emberState = "ember_state"
    case userSettings = "user_settings"
    case ghostSnapshots = "ghost_snapshots"

    var isAppendOnly: Bool {
        switch self {
        case .waterLogs, .foodLogs, .workoutSets:
            return true
        default:
            return false
        }
    }

    var conflictStrategy: ConflictStrategy {
        isAppendOnly ? .mergeAppendOnly : .lastWriteWins
    }
}