import Foundation
import SwiftData

@Model
public final class UserProfile {
    public var id: UUID = UUID()
    public var name: String = "Athlete"
    public var dailyCalorieTarget: Int = 2400
    public var dailyWaterTargetMl: Int = 3000
    public var dailyProteinTargetGrams: Double = 160.0
    public var dailyCarbsTargetGrams: Double = 250.0
    public var dailyFatTargetGrams: Double = 70.0

    public var weightKg: Double = 75.0
    public var heightCm: Double = 178.0
    public var age: Int = 26

    // HealthKit import data
    public var biologicalSex: String? = nil // "male" | "female" | nil if not set
    public var healthSyncDate: Date? = nil // When last synced with Apple Health

    // Preferences
    public var isLavaAnimationTheme: Bool = true
    public var liveActivitiesEnabled: Bool = true
    public var reminderIntervalMinutes: Int = 90
    public var soundAndHapticsEnabled: Bool = true

    public init(
        name: String = "Athlete",
        dailyCalorieTarget: Int = 2400,
        dailyWaterTargetMl: Int = 3000,
        dailyProteinTargetGrams: Double = 160.0,
        dailyCarbsTargetGrams: Double = 250.0,
        dailyFatTargetGrams: Double = 70.0,
        isLavaAnimationTheme: Bool = true
    ) {
        self.id = UUID()
        self.name = name
        self.dailyCalorieTarget = dailyCalorieTarget
        self.dailyWaterTargetMl = dailyWaterTargetMl
        self.dailyProteinTargetGrams = dailyProteinTargetGrams
        self.dailyCarbsTargetGrams = dailyCarbsTargetGrams
        self.dailyFatTargetGrams = dailyFatTargetGrams
        self.isLavaAnimationTheme = isLavaAnimationTheme
        self.liveActivitiesEnabled = true
        self.reminderIntervalMinutes = 90
        self.soundAndHapticsEnabled = true
    }
}

