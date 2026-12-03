import Foundation
import SwiftData

@Model
public final class WorkoutSession {
    public var id: UUID = UUID()
    public var date: Date = Date()
    public var name: String = "Daily Workout"
    public var durationSeconds: Int = 0
    public var isCompleted: Bool = false
    public var notes: String = ""
    public var startedAt: Date = Date()
    public var completedAt: Date? = nil
    
    @Relationship(deleteRule: .cascade)
    public var exercises: [ExerciseLog] = []
    
    public init(
        name: String = "Workout Session",
        date: Date = Date(),
        isCompleted: Bool = false,
        notes: String = ""
    ) {
        self.id = UUID()
        self.name = name
        self.date = date
        self.isCompleted = isCompleted
        self.notes = notes
        self.startedAt = date
        self.durationSeconds = 0
        self.exercises = []
    }
    
    public var totalSetsCompleted: Int {
        exercises.reduce(0) { $0 + $1.completedSetsCount }
    }
    
    public var totalVolumeKg: Double {
        exercises.reduce(0.0) { $0 + $1.totalVolumeKg }
    }
    
    public var primaryMusclesWorked: [MuscleGroup] {
        let rawList = exercises.map { $0.primaryMuscle }
        var unique: [MuscleGroup] = []
        for muscle in rawList {
            if !unique.contains(muscle) {
                unique.append(muscle)
            }
        }
        return unique
    }
}

