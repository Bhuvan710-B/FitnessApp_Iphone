import Foundation
import SwiftData

public enum StorageLocation: String, Codable, CaseIterable {
    case fridge = "Fridge"
    case freezer = "Freezer"
    case cupboard = "Cupboard"
    
    public var icon: String {
        switch self {
        case .fridge: return "refrigerator"
        case .freezer: return "snowflake"
        case .cupboard: return "cabinet.fill"
        }
    }
}

public enum SupplyCategory: String, Codable, CaseIterable {
    // Pantry Categories (Home groceries)
    case meatAndEggs = "Meat & Eggs"
    case dairy = "Dairy"
    case vegetables = "Vegetables"
    case fruit = "Fruit"
    case grainsAndFlour = "Grains & Flour"
    case oilsAndSpices = "Oils & Spices"
    case snacks = "Snacks"
    case drinks = "Drinks"
    
    // Gym / Athlete Stash (Preserved for backwards compatibility)
    case supplement = "Gym Supplements"
    case equipment = "Gym Gear"
    case hydrationAid = "Hydration Aid"
    case recovery = "Recovery & Mobility"
    
    public var icon: String {
        switch self {
        case .meatAndEggs: return "flame.fill"
        case .dairy: return "cup.and.saucer.fill"
        case .vegetables: return "carrot.fill"
        case .fruit: return "apple.logo"
        case .grainsAndFlour: return "takeoutbag.and.cup.and.straw.fill"
        case .oilsAndSpices: return "drop.triangle.fill"
        case .snacks: return "popcorn.fill"
        case .drinks: return "waterbottle.fill"
        case .supplement: return "pill.fill"
        case .equipment: return "dumbbell.fill"
        case .hydrationAid: return "drop.fill"
        case .recovery: return "heart.text.square.fill"
        }
    }
}

public typealias PantryItem = SupplyItem

@Model
public final class SupplyItem {
    public var id: UUID = UUID()
    public var name: String = ""
    public var categoryRaw: String = SupplyCategory.supplement.rawValue
    public var currentQuantity: Double = 0.0 // e.g. 1000g, 12 eggs, 30 scoops
    public var totalCapacity: Double = 30.0   // original container or package size
    public var unit: String = "servings"     // g, kg, pcs, scoops, ml, litres
    public var dailyUsage: Double = 1.0      // standard daily dose/usage
    public var restockThreshold: Double = 5.0 // low stock alert level
    public var lastUsedDate: Date? = nil
    public var targetMuscleFocus: String = "All"
    public var notes: String = ""
    public var isAvailable: Bool = true
    
    // Per-serving nutritional content for consumables
    public var caloriesPerServing: Int = 0
    public var proteinPerServing: Double = 0.0
    public var carbsPerServing: Double = 0.0
    public var fatPerServing: Double = 0.0
    
    // Pantry Expansion (Part 2)
    public var storageLocationRaw: String = StorageLocation.cupboard.rawValue
    public var expiryDate: Date? = nil
    public var isTickedInShoppingList: Bool = false
    public var addedDate: Date = Date()
    
    public var storageLocation: StorageLocation {
        get { StorageLocation(rawValue: storageLocationRaw) ?? .cupboard }
        set { storageLocationRaw = newValue.rawValue }
    }
    
    public var category: SupplyCategory {
        get {
            switch categoryRaw {
            case "Supplement", "Gym Supplements": return .supplement
            case "Equipment", "Gym Gear": return .equipment
            case "Hydration & Electrolytes", "Hydration Aid": return .hydrationAid
            case "Recovery & Mobility": return .recovery
            case "Meat & Eggs": return .meatAndEggs
            case "Dairy": return .dairy
            case "Vegetables": return .vegetables
            case "Fruit": return .fruit
            case "Grains & Flour": return .grainsAndFlour
            case "Oils & Spices": return .oilsAndSpices
            case "Snacks": return .snacks
            case "Drinks": return .drinks
            default:
                return SupplyCategory(rawValue: categoryRaw) ?? .supplement
            }
        }
        set { categoryRaw = newValue.rawValue }
    }
    
    public var daysRemaining: Int {
        if category == .equipment || category == .recovery {
            return 0 // Durable gear does not deplete by days
        }
        guard currentQuantity > 0 else { return 0 }
        let norm = Self.normalizedUnit(unit)
        let effectiveDaily: Double
        if dailyUsage == 1.0 && !["servings", "scoops", "pcs", "bars", "cans", "packs", "bottles"].contains(norm) {
            effectiveDaily = Self.defaultServingDeduction(for: self)
        } else {
            effectiveDaily = dailyUsage
        }
        guard effectiveDaily > 0 else { return 0 }
        return max(1, Int((currentQuantity / effectiveDaily).rounded()))
    }
    
    public var isLowStock: Bool {
        if category == .equipment || category == .recovery {
            return currentQuantity <= 0
        }
        return currentQuantity <= restockThreshold
    }
    
    public var daysUntilExpiry: Int? {
        guard let expiry = expiryDate else { return nil }
        let calendar = Calendar.current
        let startToday = calendar.startOfDay(for: Date())
        let startExpiry = calendar.startOfDay(for: expiry)
        let diff = calendar.dateComponents([.day], from: startToday, to: startExpiry)
        return diff.day
    }
    
    public var isExpired: Bool {
        guard let days = daysUntilExpiry else { return false }
        return days < 0
    }
    
    public var isAboutToExpire: Bool {
        guard let days = daysUntilExpiry else { return false }
        return days >= 0 && days <= 3
    }
    
    public var expiryStatusText: String? {
        guard let days = daysUntilExpiry else { return nil }
        if days < 0 {
            return "Expired"
        } else if days == 0 {
            return "Expires today"
        } else if days == 1 {
            return "Expires tomorrow"
        } else if days <= 3 {
            return "Expires in \(days) days"
        } else {
            return "Fresh for \(days) days"
        }
    }
    
    public var isInShoppingList: Bool {
        isLowStock || isExpired || isAboutToExpire || isTickedInShoppingList
    }
    
    public var fillPercentage: Double {
        guard totalCapacity > 0 else { return 0.0 }
        return min(1.0, max(0.0, currentQuantity / totalCapacity))
    }
    
    public init(
        name: String,
        category: SupplyCategory = .supplement,
        storageLocation: StorageLocation = .cupboard,
        currentQuantity: Double = 30,
        totalCapacity: Double = 30,
        unit: String = "servings",
        dailyUsage: Double = 1.0,
        restockThreshold: Double = 5.0,
        expiryDate: Date? = nil,
        caloriesPerServing: Int = 0,
        proteinPerServing: Double = 0.0,
        carbsPerServing: Double = 0.0,
        fatPerServing: Double = 0.0,
        targetMuscleFocus: String = "All",
        notes: String = ""
    ) {
        self.id = UUID()
        self.name = name
        self.categoryRaw = category.rawValue
        self.storageLocationRaw = storageLocation.rawValue
        self.currentQuantity = currentQuantity
        self.totalCapacity = totalCapacity
        self.unit = unit
        self.dailyUsage = dailyUsage
        self.restockThreshold = restockThreshold
        self.expiryDate = expiryDate
        self.caloriesPerServing = caloriesPerServing
        self.proteinPerServing = proteinPerServing
        self.carbsPerServing = carbsPerServing
        self.fatPerServing = fatPerServing
        self.lastUsedDate = Date()
        self.targetMuscleFocus = targetMuscleFocus
        self.notes = notes
        self.isAvailable = currentQuantity > 0
        self.isTickedInShoppingList = false
        self.addedDate = Date()
    }
    
    public func consume(amount: Double = 1.0) {
        let raw = max(0.0, currentQuantity - max(0.0, amount))
        let rounded = (raw * 1000).rounded() / 1000
        currentQuantity = rounded < 0.001 ? 0.0 : rounded
        lastUsedDate = Date()
        isAvailable = currentQuantity > 0
    }
    
    public func restock(amount: Double) {
        let raw = max(0.0, currentQuantity + max(0.0, amount))
        currentQuantity = (raw * 1000).rounded() / 1000
        if currentQuantity > totalCapacity {
            totalCapacity = currentQuantity
        }
        lastUsedDate = Date()
        isAvailable = currentQuantity > 0
        isTickedInShoppingList = false
    }
    
    // MARK: - Formatting & Unit Conversions
    
    public static func formatQuantity(_ val: Double) -> String {
        let clamped = max(0.0, val)
        let rounded = (clamped * 100).rounded() / 100
        if rounded.truncatingRemainder(dividingBy: 1) == 0 {
            return "\(Int(rounded))"
        }
        return String(format: "%g", rounded)
    }
    
    public static func normalizedUnit(_ unit: String) -> String {
        let lower = unit.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        switch lower {
        case "kg", "kgs", "kilo", "kilos", "kilogram", "kilograms": return "kg"
        case "g", "gm", "gms", "gram", "grams": return "g"
        case "l", "ltr", "liter", "liters", "litre", "litres": return "L"
        case "ml", "mls", "milliliter", "milliliters": return "ml"
        case "egg", "eggs": return "eggs"
        case "pc", "pcs", "piece", "pieces": return "pcs"
        case "scoop", "scoops": return "scoops"
        case "serving", "servings": return "servings"
        case "carton", "cartons": return "cartons"
        case "bottle", "bottles": return "bottles"
        case "can", "cans": return "cans"
        case "pack", "packs", "packet", "packets": return "packs"
        case "loaf", "loaves": return "loaves"
        case "slice", "slices": return "slices"
        case "box", "boxes": return "boxes"
        case "tub", "tubs": return "tubs"
        case "jar", "jars": return "jars"
        case "bag", "bags": return "bags"
        case "bunch", "bunches": return "bunches"
        case "bar", "bars": return "bars"
        default: return unit.trimmingCharacters(in: .whitespacesAndNewlines)
        }
    }
    
    /// Converts a quantity between compatible units (`g <-> kg`, `ml <-> L`, `eggs <-> pcs`, or identical units).
    public static func convertQuantity(_ qty: Double, from sourceUnit: String, to targetUnit: String) -> Double? {
        let src = normalizedUnit(sourceUnit)
        let dst = normalizedUnit(targetUnit)
        if src.caseInsensitiveCompare(dst) == .orderedSame {
            return qty
        }
        if src == "g" && dst == "kg" { return qty / 1000.0 }
        if src == "kg" && dst == "g" { return qty * 1000.0 }
        if src == "ml" && dst == "L" { return qty / 1000.0 }
        if src == "L" && dst == "ml" { return qty * 1000.0 }
        if src == "tubs" && (dst == "servings" || dst == "scoops") { return qty * 30.0 }
        let countUnits: Set<String> = ["eggs", "pcs"]
        if countUnits.contains(src) && countUnits.contains(dst) {
            return qty
        }
        return nil
    }
    
    /// Unit- and item-aware single-serving deduction for meals and 1-tap stash logs.
    public static func defaultServingDeduction(for item: SupplyItem, quantityMultiplier: Double = 1.0) -> Double {
        let lower = item.name.lowercased()
        let unit = normalizedUnit(item.unit)
        
        let perServing: Double
        switch unit {
        case "kg":
            if lower.contains("creatine") { perServing = 0.005 }
            else if lower.contains("whey") || lower.contains("protein") || lower.contains("casein") { perServing = 0.03 }
            else if lower.contains("oat") { perServing = 0.05 }
            else if lower.contains("oil") || lower.contains("ghee") || lower.contains("butter") || lower.contains("peanut butter") || lower.contains("almond butter") { perServing = 0.015 }
            else if lower.contains("spinach") || lower.contains("greens") { perServing = 0.06 }
            else if lower.contains("bread") || lower.contains("roti") { perServing = 0.06 }
            else if lower.contains("paneer") || lower.contains("tomato") { perServing = 0.1 }
            else { perServing = 0.15 }
        case "g":
            if lower.contains("creatine") { perServing = 5.0 }
            else if lower.contains("whey") || lower.contains("protein") || lower.contains("casein") { perServing = 30.0 }
            else if lower.contains("oat") { perServing = 50.0 }
            else if lower.contains("oil") || lower.contains("ghee") || lower.contains("butter") || lower.contains("peanut butter") || lower.contains("almond butter") { perServing = 15.0 }
            else if lower.contains("spinach") || lower.contains("greens") { perServing = 60.0 }
            else if lower.contains("bread") || lower.contains("roti") { perServing = 60.0 }
            else if lower.contains("paneer") || lower.contains("tomato") { perServing = 100.0 }
            else { perServing = 150.0 }
        case "L":
            if lower.contains("oil") || lower.contains("ghee") { perServing = 0.015 }
            else { perServing = 0.25 }
        case "ml":
            if lower.contains("oil") || lower.contains("ghee") { perServing = 15.0 }
            else { perServing = 250.0 }
        case "eggs":
            perServing = 2.0
        case "loaves":
            perServing = 0.2
        case "tubs", "bags", "boxes", "bottles":
            perServing = 0.05
        case "cartons":
            perServing = 0.25
        default:
            perServing = (lower.contains("egg") && unit == "pcs") ? 2.0 : 1.0
        }
        return perServing * max(0.0, quantityMultiplier)
    }
}
