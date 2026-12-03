import Foundation

// MARK: - HealthSnapshot
public struct HealthSnapshot {
    public var age: Int?
    public var biologicalSex: String?
    public var heightCm: Double?
    public var weightKg: Double?
    public var todaySteps: Int = 0
    public var dietaryWater: Double?

    public init(
        age: Int? = nil,
        biologicalSex: String? = nil,
        heightCm: Double? = nil,
        weightKg: Double? = nil,
        todaySteps: Int = 0,
        dietaryWater: Double? = nil
    ) {
        self.age = age
        self.biologicalSex = biologicalSex
        self.heightCm = heightCm
        self.weightKg = weightKg
        self.todaySteps = todaySteps
        self.dietaryWater = dietaryWater
    }

    public var isComplete: Bool {
        age != nil && biologicalSex != nil && heightCm != nil && weightKg != nil
    }

    public func missingRequiredFields() -> [String] {
        var missing: [String] = []
        if age == nil { missing.append("age") }
        if biologicalSex == nil { missing.append("biologicalSex") }
        if heightCm == nil { missing.append("height") }
        if weightKg == nil { missing.append("weight") }
        return missing
    }
}