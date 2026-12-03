import Foundation
import SwiftData

// MARK: - MealType Enum
public enum MealType: String, Codable, CaseIterable {
    case breakfast = "Breakfast"
    case lunch = "Lunch"
    case dinner = "Dinner"
    case snack = "Snacks"
    
    public var iconName: String {
        switch self {
        case .breakfast: return "sun.horizon.fill"
        case .lunch: return "sun.max.fill"
        case .dinner: return "moon.stars.fill"
        case .snack: return "apple.logo"
        }
    }
}

// MARK: - SetEntry (Individual Workout Set)
@Model
public final class SetEntry {
    public var id: UUID = UUID()
    public var setNumber: Int = 1
    public var exerciseName: String = ""
    public var weightKg: Double = 0.0
    public var reps: Int = 10
    public var timestamp: Date = Date()
    public var isCompleted: Bool = false
    public var isPR: Bool = false // Personal Record flag for celebratory animations!
    public var isWarmup: Bool = false // Warm-up sets are excluded from ghost comparison (Rule G4)
    public var restSeconds: Int = 90
    public var rpe: Double? = nil
    
    public init(
        setNumber: Int = 1,
        exerciseName: String = "",
        weightKg: Double = 0.0,
        reps: Int = 10,
        isCompleted: Bool = false,
        isPR: Bool = false,
        isWarmup: Bool = false,
        restSeconds: Int = 90,
        timestamp: Date = Date(),
        rpe: Double? = nil
    ) {
        self.id = UUID()
        self.setNumber = setNumber
        self.exerciseName = exerciseName
        self.weightKg = weightKg
        self.reps = reps
        self.isCompleted = isCompleted
        self.isPR = isPR
        self.isWarmup = isWarmup
        self.restSeconds = restSeconds
        self.timestamp = timestamp
        self.rpe = rpe
    }
    
    public var volumeKg: Double {
        weightKg * Double(reps)
    }
}

// MARK: - WaterLog (Hydration Logs)
@Model
public final class WaterLog {
    public var id: UUID = UUID()
    public var timestamp: Date = Date()
    public var amountMl: Int = 250
    
    public init(amountMl: Int = 250, timestamp: Date = Date()) {
        self.id = UUID()
        self.amountMl = amountMl
        self.timestamp = timestamp
    }
}

// MARK: - FoodLog (Nutrition & Macro Logs)
@Model
public final class FoodLog {
    public var id: UUID = UUID()
    public var timestamp: Date = Date()
    public var name: String = "Meal"
    public var mealType: String = "Breakfast"
    public var calories: Int = 0
    public var proteinGrams: Double = 0.0
    public var carbsGrams: Double = 0.0
    public var fatGrams: Double = 0.0
    
    public init(
        name: String,
        mealType: MealType = .breakfast,
        calories: Int,
        proteinGrams: Double = 0.0,
        carbsGrams: Double = 0.0,
        fatGrams: Double = 0.0,
        timestamp: Date = Date()
    ) {
        self.id = UUID()
        self.name = name
        self.mealType = mealType.rawValue
        self.calories = calories
        self.proteinGrams = proteinGrams
        self.carbsGrams = carbsGrams
        self.fatGrams = fatGrams
        self.timestamp = timestamp
    }
    
    public init(
        name: String,
        mealTypeString: String,
        calories: Int,
        proteinGrams: Double = 0.0,
        carbsGrams: Double = 0.0,
        fatGrams: Double = 0.0,
        timestamp: Date = Date()
    ) {
        self.id = UUID()
        self.name = name
        self.mealType = mealTypeString
        self.calories = calories
        self.proteinGrams = proteinGrams
        self.carbsGrams = carbsGrams
        self.fatGrams = fatGrams
        self.timestamp = timestamp
    }
}

// MARK: - DailyGoal & User Preferences
@Model
public final class DailyGoal {
    public var id: UUID = UUID()
    public var calorieGoal: Int = 2400
    public var waterGoalMl: Int = 3000
    public var setsGoal: Int = 16
    public var proteinGoalGrams: Double = 160.0
    public var carbsGoalGrams: Double = 250.0
    public var fatGoalGrams: Double = 70.0
    
    public var streakDays: Int = 5
    public var lastActiveDate: Date = Date()
    public var hasOnboarded: Bool = false {
        didSet {
            // Reset related state when re-onboarding
            if !hasOnboarded {
                healthKitEnabled = false
                // Could also reset other state here
            }
        }
    }
    public var healthKitEnabled: Bool = false {
        didSet {
            print("HealthKit enabled state changed to: \(healthKitEnabled)")
        }
    }
    public var soundAndHapticsEnabled: Bool = true
    
    public init(
        calorieGoal: Int = 2400,
        waterGoalMl: Int = 3000,
        setsGoal: Int = 16,
        proteinGoalGrams: Double = 160.0,
        carbsGoalGrams: Double = 250.0,
        fatGoalGrams: Double = 70.0
    ) {
        self.id = UUID()
        self.calorieGoal = calorieGoal
        self.waterGoalMl = waterGoalMl
        self.setsGoal = setsGoal
        self.proteinGoalGrams = proteinGoalGrams
        self.carbsGoalGrams = carbsGoalGrams
        self.fatGoalGrams = fatGoalGrams
        self.streakDays = 5
        self.lastActiveDate = Date()
        self.hasOnboarded = false
        self.healthKitEnabled = false
        self.soundAndHapticsEnabled = true
    }
}

// Backward-compatibility Aliases
public typealias WaterEntry = WaterLog
public typealias NutritionEntry = FoodLog
public typealias SetRecord = SetEntry
