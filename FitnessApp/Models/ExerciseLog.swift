import Foundation
import SwiftData

@Model
public final class ExerciseLog {
    public var id: UUID = UUID()
    public var exerciseId: String = ""
    public var exerciseName: String = ""
    public var primaryMuscleRaw: String = "Chest"
    public var notes: String = ""
    public var orderIndex: Int = 0
    
    @Relationship(deleteRule: .cascade)
    public var sets: [SetRecord] = []
    
    public init(
        exerciseId: String = UUID().uuidString,
        exerciseName: String,
        primaryMuscle: MuscleGroup,
        orderIndex: Int = 0,
        notes: String = ""
    ) {
        self.id = UUID()
        self.exerciseId = exerciseId
        self.exerciseName = exerciseName
        self.primaryMuscleRaw = primaryMuscle.rawValue
        self.orderIndex = orderIndex
        self.notes = notes
        self.sets = []
    }
    
    public var primaryMuscle: MuscleGroup {
        MuscleGroup(rawValue: primaryMuscleRaw) ?? .chest
    }
    
    public var completedSetsCount: Int {
        sets.filter { $0.isCompleted }.count
    }
    
    public var totalVolumeKg: Double {
        sets.filter { $0.isCompleted }.reduce(0.0) { $0 + ($1.weightKg * Double($1.reps)) }
    }
}

