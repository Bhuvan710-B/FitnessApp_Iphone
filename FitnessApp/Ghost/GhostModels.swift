import Foundation
import SwiftData

// MARK: - Ghost Kind (Rule G3: Last session, Best session, Average of last 3)
public enum GhostKind: String, Codable, CaseIterable, Identifiable {
    case last = "last"
    case best = "best"
    case avg3 = "avg3"
    
    public var id: String { rawValue }
    
    public var title: String {
        switch self {
        case .last: return "Last Session"
        case .best: return "Best Session"
        case .avg3: return "Average of 3"
        }
    }
    
    public var shortDescription: String {
        switch self {
        case .last: return "Race against your most recent workout of this exercise"
        case .best: return "Race your all-time peak total volume performance"
        case .avg3: return "Match your consistent average output across the last 3 workouts"
        }
    }
}

// MARK: - Ghost Set (Single Set Snapshot)
public struct GhostSet: Codable, Hashable, Identifiable {
    public var id: UUID
    public var setNumber: Int
    public var weightKg: Double
    public var reps: Int
    public var restSeconds: Int
    public var isWarmup: Bool
    
    public init(
        id: UUID = UUID(),
        setNumber: Int = 1,
        weightKg: Double = 0.0,
        reps: Int = 10,
        restSeconds: Int = 90,
        isWarmup: Bool = false
    ) {
        self.id = id
        self.setNumber = setNumber
        self.weightKg = weightKg
        self.reps = reps
        self.restSeconds = restSeconds
        self.isWarmup = isWarmup
    }
    
    public var volumeKg: Double {
        weightKg * Double(reps)
    }
}

// MARK: - Ghost Comparison Status
public enum GhostComparisonStatus: String, Codable {
    case ahead = "ahead"
    case level = "level"
    case behind = "behind"
    case none = "none" // First time doing exercise (no ghost baseline)
    
    public var shortLabel: String {
        switch self {
        case .ahead: return "Ahead"
        case .level: return "Level"
        case .behind: return "Chasing"
        case .none: return "Setting Ghost"
        }
    }
}

// MARK: - Ghost Set Delta (Individual set comparison breakdown)
public struct GhostSetDelta: Identifiable, Equatable {
    public var id: UUID = UUID()
    public var setNumber: Int
    public var userWeightKg: Double
    public var userReps: Int
    public var userRestSeconds: Int
    public var ghostWeightKg: Double
    public var ghostReps: Int
    public var ghostRestSeconds: Int
    public var repsDelta: Int          // user - ghost
    public var weightDelta: Double     // user - ghost
    public var volumeDelta: Double     // userVolume - ghostVolume
    public var restDeltaSeconds: Int   // user - ghost
    public var status: GhostComparisonStatus
    public var isUserCompleted: Bool
    
    public init(
        setNumber: Int,
        userWeightKg: Double,
        userReps: Int,
        userRestSeconds: Int,
        ghostWeightKg: Double,
        ghostReps: Int,
        ghostRestSeconds: Int,
        repsDelta: Int,
        weightDelta: Double,
        volumeDelta: Double,
        restDeltaSeconds: Int,
        status: GhostComparisonStatus,
        isUserCompleted: Bool
    ) {
        self.setNumber = setNumber
        self.userWeightKg = userWeightKg
        self.userReps = userReps
        self.userRestSeconds = userRestSeconds
        self.ghostWeightKg = ghostWeightKg
        self.ghostReps = ghostReps
        self.ghostRestSeconds = ghostRestSeconds
        self.repsDelta = repsDelta
        self.weightDelta = weightDelta
        self.volumeDelta = volumeDelta
        self.restDeltaSeconds = restDeltaSeconds
        self.status = status
        self.isUserCompleted = isUserCompleted
    }
}

// MARK: - Ghost Comparison Result (Overall Exercise Race State)
public struct GhostComparisonResult: Equatable {
    public var status: GhostComparisonStatus
    public var cumulativeUserVolume: Double
    public var cumulativeGhostVolume: Double
    public var cumulativeVolumeDelta: Double
    public var repsDeltaTotal: Int
    public var beatenSetsCount: Int
    public var tiedSetsCount: Int
    public var trailingSetsCount: Int
    public var currentSetNumber: Int
    public var totalSetsCount: Int
    public var setDeltas: [GhostSetDelta]
    public var encouragingMessage: String
    public var ghostSetSummary: String
    
    public init(
        status: GhostComparisonStatus = .none,
        cumulativeUserVolume: Double = 0.0,
        cumulativeGhostVolume: Double = 0.0,
        cumulativeVolumeDelta: Double = 0.0,
        repsDeltaTotal: Int = 0,
        beatenSetsCount: Int = 0,
        tiedSetsCount: Int = 0,
        trailingSetsCount: Int = 0,
        currentSetNumber: Int = 1,
        totalSetsCount: Int = 1,
        setDeltas: [GhostSetDelta] = [],
        encouragingMessage: String = "",
        ghostSetSummary: String = ""
    ) {
        self.status = status
        self.cumulativeUserVolume = cumulativeUserVolume
        self.cumulativeGhostVolume = cumulativeGhostVolume
        self.cumulativeVolumeDelta = cumulativeVolumeDelta
        self.repsDeltaTotal = repsDeltaTotal
        self.beatenSetsCount = beatenSetsCount
        self.tiedSetsCount = tiedSetsCount
        self.trailingSetsCount = trailingSetsCount
        self.currentSetNumber = currentSetNumber
        self.totalSetsCount = totalSetsCount
        self.setDeltas = setDeltas
        self.encouragingMessage = encouragingMessage
        self.ghostSetSummary = ghostSetSummary
    }
}

// MARK: - Ghost Final Score
public struct GhostFinalScore: Equatable {
    public var totalVolumeDelta: Double
    public var countOfSetsBeaten: Int
    public var countOfSetsTied: Int
    public var countOfSetsLost: Int
    public var isWinner: Bool
    public var summaryMessage: String
    
    public init(
        totalVolumeDelta: Double,
        countOfSetsBeaten: Int,
        countOfSetsTied: Int,
        countOfSetsLost: Int,
        isWinner: Bool,
        summaryMessage: String
    ) {
        self.totalVolumeDelta = totalVolumeDelta
        self.countOfSetsBeaten = countOfSetsBeaten
        self.countOfSetsTied = countOfSetsTied
        self.countOfSetsLost = countOfSetsLost
        self.isWinner = isWinner
        self.summaryMessage = summaryMessage
    }
}

// MARK: - Ghost Race Record (Win/Loss Trend Tracking - Part 3)
public struct GhostRaceRecord: Codable, Identifiable, Equatable {
    public var id: UUID = UUID()
    public var exerciseName: String
    public var date: Date
    public var didBeatGhost: Bool
    public var volumeDeltaKg: Double
    public var beatenSetsCount: Int
    public var totalSetsCount: Int
    
    public init(
        id: UUID = UUID(),
        exerciseName: String,
        date: Date = Date(),
        didBeatGhost: Bool,
        volumeDeltaKg: Double,
        beatenSetsCount: Int,
        totalSetsCount: Int
    ) {
        self.id = id
        self.exerciseName = exerciseName
        self.date = date
        self.didBeatGhost = didBeatGhost
        self.volumeDeltaKg = volumeDeltaKg
        self.beatenSetsCount = beatenSetsCount
        self.totalSetsCount = totalSetsCount
    }
}

// MARK: - Ghost Snapshot (SwiftData Persistent Model)
@Model
public final class GhostSnapshot {
    public var id: UUID = UUID()
    public var exerciseId: String = ""
    public var exerciseName: String = ""
    public var sourceSessionId: UUID? = nil
    public var kindRaw: String = "last"
    public var createdAt: Date = Date()
    
    // Serialized Ghost Sets (Codable)
    public var sets: [GhostSet] = []
    
    public init(
        exerciseId: String,
        exerciseName: String,
        sourceSessionId: UUID? = nil,
        kind: GhostKind = .last,
        sets: [GhostSet] = [],
        createdAt: Date = Date()
    ) {
        self.id = UUID()
        self.exerciseId = exerciseId
        self.exerciseName = exerciseName
        self.sourceSessionId = sourceSessionId
        self.kindRaw = kind.rawValue
        self.sets = sets
        self.createdAt = createdAt
    }
    
    public var kind: GhostKind {
        get { GhostKind(rawValue: kindRaw) ?? .last }
        set { kindRaw = newValue.rawValue }
    }
    
    public var totalVolumeKg: Double {
        sets.filter { !$0.isWarmup }.reduce(0.0) { $0 + $1.volumeKg }
    }
    
    public var workingSets: [GhostSet] {
        sets.filter { !$0.isWarmup }.sorted { $0.setNumber < $1.setNumber }
    }
}
