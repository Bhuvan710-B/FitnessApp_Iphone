import Foundation
import ActivityKit

// MARK: - 1. Workout Live Activity Attributes (R3: Ember Workout Island)
public struct WorkoutActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var exerciseName: String
        public var currentSet: Int
        public var totalSets: Int
        public var weightKg: Double
        public var reps: Int
        public var poseRaw: String // "idle", "lifting", "resting", "celebrate"
        public var isResting: Bool
        public var restEndDate: Date?
        public var restSecondsTotal: Int
        public var workoutStartDate: Date
        public var isEndingSummary: Bool
        public var summaryXpEarned: Int
        public var evolutionProgress: Double
        public var temporaryReminderMessage: String?
        public var totalDurationSeconds: Int
        public var totalVolumeKg: Double
        public var isPR: Bool
        public var prDeltaKg: Double
        public var isQuickLog: Bool
        
        public var pose: String { poseRaw }
        
        public init(
            exerciseName: String = "Bench Press",
            currentSet: Int = 1,
            totalSets: Int = 4,
            weightKg: Double = 80.0,
            reps: Int = 10,
            poseRaw: String = "idle",
            isResting: Bool = false,
            restEndDate: Date? = nil,
            restSecondsTotal: Int = 60,
            workoutStartDate: Date = Date(),
            isEndingSummary: Bool = false,
            summaryXpEarned: Int = 0,
            evolutionProgress: Double = 0.0,
            temporaryReminderMessage: String? = nil,
            totalDurationSeconds: Int = 0,
            totalVolumeKg: Double = 0.0,
            isPR: Bool = false,
            prDeltaKg: Double = 5.0,
            isQuickLog: Bool = false
        ) {
            self.exerciseName = exerciseName
            self.currentSet = currentSet
            self.totalSets = totalSets
            self.weightKg = weightKg
            self.reps = reps
            self.poseRaw = poseRaw
            self.isResting = isResting
            self.restEndDate = restEndDate
            self.restSecondsTotal = restSecondsTotal
            self.workoutStartDate = workoutStartDate
            self.isEndingSummary = isEndingSummary
            self.summaryXpEarned = summaryXpEarned
            self.evolutionProgress = evolutionProgress
            self.temporaryReminderMessage = temporaryReminderMessage
            self.totalDurationSeconds = totalDurationSeconds
            self.totalVolumeKg = totalVolumeKg
            self.isPR = isPR
            self.prDeltaKg = prDeltaKg
            self.isQuickLog = isQuickLog
        }
    }
    
    public var sessionName: String
    public var startDate: Date
    
    public init(sessionName: String = "Live Workout", startDate: Date = Date()) {
        self.sessionName = sessionName
        self.startDate = startDate
    }
}

// MARK: - 2. Water Reminder Live Activity Attributes (R2 & R4 Merged Reminder Island)
public struct WaterActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var currentAmountMl: Int
        public var targetAmountMl: Int
        public var message: String
        public var reminderTypeRaw: String // "water", "stretch", "meal"
        public var isSuccess: Bool
        public var successText: String
        public var isSnoozed: Bool
        public var amountLogged: Int
        public var timestamp: Date
        
        public var remainingMl: Int {
            max(0, targetAmountMl - currentAmountMl)
        }
        
        public var progress: Double {
            guard targetAmountMl > 0 else { return 0.0 }
            return min(1.0, max(0.0, Double(currentAmountMl) / Double(targetAmountMl)))
        }
        
        public init(
            currentAmountMl: Int = 0,
            targetAmountMl: Int = 3000,
            message: String = "Time to hydrate! Keep cellular power high.",
            reminderTypeRaw: String = "water",
            isSuccess: Bool = false,
            successText: String = "+250 ml logged",
            isSnoozed: Bool = false,
            amountLogged: Int = 0,
            timestamp: Date = Date()
        ) {
            self.currentAmountMl = currentAmountMl
            self.targetAmountMl = targetAmountMl
            self.message = message
            self.reminderTypeRaw = reminderTypeRaw
            self.isSuccess = isSuccess
            self.successText = successText
            self.isSnoozed = isSnoozed
            self.amountLogged = amountLogged
            self.timestamp = timestamp
        }
    }
    
    public var title: String
    
    public init(title: String = "Water Reminder") {
        self.title = title
    }
}
