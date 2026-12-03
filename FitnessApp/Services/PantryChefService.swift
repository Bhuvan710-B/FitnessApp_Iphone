import Foundation
import SwiftData
import SwiftUI

public struct PantryMealSuggestion: Identifiable {
    public var id = UUID()
    public var title: String
    public var headline: String
    public var description: String
    public var calories: Int
    public var proteinGrams: Double
    public var carbsGrams: Double
    public var fatGrams: Double
    public var requiredItems: [(pantryItemName: String, amountToDeduct: Double, unit: String)]
    public var icon: String
    public var accentColor: Color
}

public struct PantryChefService {
    
    /// Generates smart recipe suggestions based on what is currently stocked in the user's pantry
    public static func suggestMeal(from pantry: [SupplyItem], tone: PersonalityTone = .encouraging) -> PantryMealSuggestion? {
        let available = pantry.filter { $0.currentQuantity > 0 }
        guard !available.isEmpty else { return nil }
        
        let hasItem: (String) -> SupplyItem? = { keyword in
            available.first { $0.name.localizedCaseInsensitiveContains(keyword) }
        }
        
        // 1. Chicken & Rice
        if let chicken = hasItem("chicken"), let rice = hasItem("rice") {
            let desc = emberSuggestionText(
                items: "chicken and rice",
                storage: "\(chicken.storageLocation.rawValue.lowercased()) and \(rice.storageLocation.rawValue.lowercased())",
                protein: 48,
                tone: tone
            )
            return PantryMealSuggestion(
                title: "Grilled Chicken & Rice Bowl",
                headline: "Chicken & Rice ready in your pantry",
                description: desc,
                calories: 420,
                proteinGrams: 48.0,
                carbsGrams: 45.0,
                fatGrams: 5.0,
                requiredItems: [
                    (chicken.name, SupplyItem.normalizedUnit(chicken.unit) == "kg" ? 0.2 : (SupplyItem.normalizedUnit(chicken.unit) == "g" ? 200 : SupplyItem.defaultServingDeduction(for: chicken)), chicken.unit),
                    (rice.name, SupplyItem.normalizedUnit(rice.unit) == "kg" ? 0.15 : (SupplyItem.normalizedUnit(rice.unit) == "g" ? 150 : SupplyItem.defaultServingDeduction(for: rice)), rice.unit)
                ],
                icon: "fork.knife",
                accentColor: Color(hex: "#73F233")
            )
        }
        
        // 2. Eggs & Bread
        if let eggs = hasItem("egg"), let bread = hasItem("bread") ?? hasItem("roti") {
            let desc = emberSuggestionText(
                items: "fresh eggs and bread",
                storage: "\(eggs.storageLocation.rawValue.lowercased()) and \(bread.storageLocation.rawValue.lowercased())",
                protein: 27,
                tone: tone
            )
            return PantryMealSuggestion(
                title: "Scrambled Eggs on Toast",
                headline: "Eggs & Bread available",
                description: desc,
                calories: 350,
                proteinGrams: 27.0,
                carbsGrams: 28.0,
                fatGrams: 14.0,
                requiredItems: [
                    (eggs.name, SupplyItem.normalizedUnit(eggs.unit) == "kg" ? 0.15 : (SupplyItem.normalizedUnit(eggs.unit) == "g" ? 150 : 3), eggs.unit),
                    (bread.name, SupplyItem.defaultServingDeduction(for: bread), bread.unit)
                ],
                icon: "circle.circle.fill",
                accentColor: Color(hex: "#FFD700")
            )
        }
        
        // 3. Paneer & Rice
        if let paneer = hasItem("paneer"), let rice = hasItem("rice") {
            let desc = emberSuggestionText(
                items: "paneer and rice",
                storage: "\(paneer.storageLocation.rawValue.lowercased()) and \(rice.storageLocation.rawValue.lowercased())",
                protein: 32,
                tone: tone
            )
            return PantryMealSuggestion(
                title: "Paneer & Rice Bowl",
                headline: "Fresh Paneer & Rice in stock",
                description: desc,
                calories: 490,
                proteinGrams: 32.0,
                carbsGrams: 48.0,
                fatGrams: 18.0,
                requiredItems: [
                    (paneer.name, SupplyItem.normalizedUnit(paneer.unit) == "kg" ? 0.15 : (SupplyItem.normalizedUnit(paneer.unit) == "g" ? 150 : SupplyItem.defaultServingDeduction(for: paneer)), paneer.unit),
                    (rice.name, SupplyItem.normalizedUnit(rice.unit) == "kg" ? 0.15 : (SupplyItem.normalizedUnit(rice.unit) == "g" ? 150 : SupplyItem.defaultServingDeduction(for: rice)), rice.unit)
                ],
                icon: "square.fill",
                accentColor: Color(hex: "#00E5FF")
            )
        }
        
        // 4. Whey & Oats
        if let whey = hasItem("whey") ?? hasItem("protein"), let oats = hasItem("oat") {
            let desc = emberSuggestionText(
                items: "whey protein and oats",
                storage: "pantry cupboard",
                protein: 30,
                tone: tone
            )
            return PantryMealSuggestion(
                title: "High-Protein Oatmeal",
                headline: "Whey & Oats ready to mix",
                description: desc,
                calories: 310,
                proteinGrams: 30.0,
                carbsGrams: 34.0,
                fatGrams: 4.0,
                requiredItems: [
                    (whey.name, SupplyItem.defaultServingDeduction(for: whey), whey.unit),
                    (oats.name, SupplyItem.defaultServingDeduction(for: oats), oats.unit)
                ],
                icon: "sun.max.fill",
                accentColor: Color(hex: "#FF8C00")
            )
        }
        
        // 5. Greek Yogurt & Fruit
        if let yogurt = hasItem("yogurt") ?? hasItem("curd"), let fruit = hasItem("banana") ?? hasItem("apple") ?? hasItem("fruit") {
            return PantryMealSuggestion(
                title: "Greek Yogurt & Fruit Bowl",
                headline: "Yogurt & Fresh Fruit ready",
                description: "You have yogurt and fruit in your pantry. Enjoy a clean 22g protein snack.",
                calories: 220,
                proteinGrams: 22.0,
                carbsGrams: 28.0,
                fatGrams: 1.5,
                requiredItems: [
                    (yogurt.name, SupplyItem.normalizedUnit(yogurt.unit) == "kg" ? 0.2 : (SupplyItem.normalizedUnit(yogurt.unit) == "g" ? 200 : SupplyItem.defaultServingDeduction(for: yogurt)), yogurt.unit),
                    (fruit.name, SupplyItem.normalizedUnit(fruit.unit) == "kg" ? 0.12 : (SupplyItem.normalizedUnit(fruit.unit) == "g" ? 120 : 1), fruit.unit)
                ],
                icon: "cup.and.saucer.fill",
                accentColor: Color.pink
            )
        }
        
        // 6. Single Star Item Fallback
        if let topItem = available.first(where: { $0.proteinPerServing >= 15.0 }) {
            return PantryMealSuggestion(
                title: "Quick \(topItem.name) Serving",
                headline: "\(topItem.name) ready in \(topItem.storageLocation.rawValue)",
                description: "You have \(topItem.name) in your \(topItem.storageLocation.rawValue.lowercased()). A quick portion delivers \(Int(topItem.proteinPerServing))g of clean protein.",
                calories: topItem.caloriesPerServing > 0 ? topItem.caloriesPerServing : Int(topItem.proteinPerServing * 4),
                proteinGrams: topItem.proteinPerServing,
                carbsGrams: topItem.carbsPerServing,
                fatGrams: topItem.fatPerServing,
                requiredItems: [(topItem.name, SupplyItem.defaultServingDeduction(for: topItem), topItem.unit)],
                icon: topItem.category.icon,
                accentColor: Color(hex: "#73F233")
            )
        }
        
        return nil
    }
    
    private static func emberSuggestionText(items: String, storage: String, protein: Int, tone: PersonalityTone) -> String {
        switch tone {
        case .encouraging:
            return "You have \(items) in your \(storage). Here's a balanced meal with \(protein)g of protein that fits your daily target."
        case .fiery:
            return "You have \(items) locked and loaded in your \(storage)! Cook this up for an epic \(protein)g protein hit!"
        case .stoic:
            return "Pantry inventory confirms \(items). Fueling with \(protein)g protein maintains discipline."
        case .playful:
            return "Chef Ember found \(items) in your \(storage)! Whip this up for a yummy \(protein)g protein boost!"
        }
    }
}
