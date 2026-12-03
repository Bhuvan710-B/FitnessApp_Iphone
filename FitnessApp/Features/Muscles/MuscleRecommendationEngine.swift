import Foundation

public struct MuscleRecoveryStatus: Identifiable {
    public let muscle: MuscleGroup
    public let hoursSinceLastWorkout: Double?
    public let recoveryPercentage: Double // 0.0 (just worked out) to 1.0 (fully recovered)
    public let isReadyToTrain: Bool
    public let recommendedExercises: [ExerciseItem]
    
    public var id: String { muscle.id }
}

public final class MuscleRecommendationEngine {
    public static func evaluate(
        muscle: MuscleGroup,
        sessions: [WorkoutSession],
        currentDate: Date = Date()
    ) -> MuscleRecoveryStatus {
        // Find most recent completed workout that trained this muscle
        var lastTrainedDate: Date? = nil
        var totalRecentSets = 0
        
        let sortedSessions = sessions.filter { $0.isCompleted }.sorted { $0.date > $1.date }
        
        for session in sortedSessions {
            let setsForMuscle = session.exercises
                .filter { $0.primaryMuscle == muscle }
                .reduce(0) { $0 + $1.completedSetsCount }
            
            if setsForMuscle > 0 {
                if lastTrainedDate == nil {
                    lastTrainedDate = session.date
                }
                // Sets within last 4 days contribute to fatigue
                let daysAgo = currentDate.timeIntervalSince(session.date) / 86400.0
                if daysAgo <= 4.0 {
                    totalRecentSets += setsForMuscle
                }
            }
        }
        
        let allExercisesForMuscle = ExerciseCatalog.exercises(for: muscle)
        
        guard let lastTrained = lastTrainedDate else {
            // Never trained: completely recovered and ready
            return MuscleRecoveryStatus(
                muscle: muscle,
                hoursSinceLastWorkout: nil,
                recoveryPercentage: 1.0,
                isReadyToTrain: true,
                recommendedExercises: Array(allExercisesForMuscle.prefix(3))
            )
        }
        
        let hoursSince = currentDate.timeIntervalSince(lastTrained) / 3600.0
        let targetRecoveryHours = Double(muscle.recommendedRecoveryHours)
        let recoveryRatio = min(1.0, max(0.0, hoursSince / targetRecoveryHours))
        
        let isReady = recoveryRatio >= 0.85
        
        return MuscleRecoveryStatus(
            muscle: muscle,
            hoursSinceLastWorkout: hoursSince,
            recoveryPercentage: recoveryRatio,
            isReadyToTrain: isReady,
            recommendedExercises: Array(allExercisesForMuscle.prefix(3))
        )
    }
    
    public static func evaluateAll(
        sessions: [WorkoutSession],
        currentDate: Date = Date()
    ) -> [MuscleRecoveryStatus] {
        MuscleGroup.allCases.map { evaluate(muscle: $0, sessions: sessions, currentDate: currentDate) }
    }
    
    public static func topRecommendedMuscles(
        sessions: [WorkoutSession],
        currentDate: Date = Date()
    ) -> [MuscleRecoveryStatus] {
        evaluateAll(sessions: sessions, currentDate: currentDate)
            .sorted { (a, b) -> Bool in
                // Ready first, then highest recovery percentage
                if a.isReadyToTrain != b.isReadyToTrain {
                    return a.isReadyToTrain && !b.isReadyToTrain
                }
                return a.recoveryPercentage > b.recoveryPercentage
            }
    }
}

