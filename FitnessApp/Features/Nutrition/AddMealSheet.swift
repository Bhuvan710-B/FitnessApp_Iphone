import SwiftUI
import SwiftData

// MARK: - Everyday Whole Food Ingredient Model
public struct CookingIngredient: Identifiable, Hashable {
    public let id: String
    public let name: String
    public let category: IngredientCategory
    public let portionDesc: String
    public let proteinGrams: Double
    public let carbsGrams: Double
    public let fatGrams: Double
    public let icon: String
    
    public var calories: Int {
        Int(((proteinGrams * 4.0) + (carbsGrams * 4.0) + (fatGrams * 9.0)).rounded())
    }
    
    public enum IngredientCategory: String, CaseIterable {
        case protein = "Proteins"
        case carbs = "Carbs & Grains"
        case fats = "Fats & Dairy"
        case veggies = "Veggies & Fruits"
    }
}

public struct SelectedPlateItem: Identifiable, Hashable {
    public var id: String { ingredient.id }
    public let ingredient: CookingIngredient
    public var quantity: Double // Multiplier (1.0 = 1 portion)
    
    public var itemProtein: Double { ingredient.proteinGrams * quantity }
    public var itemCarbs: Double { ingredient.carbsGrams * quantity }
    public var itemFat: Double { ingredient.fatGrams * quantity }
    public var itemCalories: Int {
        Int(((itemProtein * 4.0) + (itemCarbs * 4.0) + (itemFat * 9.0)).rounded())
    }
}

public struct AddMealSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FoodLog.timestamp, order: .reverse) private var pastFoodLogs: [FoodLog]
    @Query(sort: \SupplyItem.name) private var stashSupplies: [SupplyItem]
    
    @State private var mealName: String = ""
    @State private var mealType: MealType = .breakfast
    @State private var selectedIngredients: [SelectedPlateItem] = []
    @State private var ingredientSearch: String = ""
    @State private var activeCategory: CookingIngredient.IngredientCategory = .protein
    
    // Accidental duplicate / excess confirmation
    @State private var showingExcessConfirmationAlert: Bool = false
    
    // Pantry deduction toggle (Part 2)
    @State private var deductFromPantry: Bool = true
    
    // Optional Manual Adjustments
    @State private var manualOverrideActive: Bool = false
    @State private var manualCaloriesString: String = ""
    @State private var manualProteinString: String = ""
    @State private var manualCarbsString: String = ""
    @State private var manualFatString: String = ""
    
    private var distinctRecentMeals: [FoodLog] {
        var seen = Set<String>()
        var unique: [FoodLog] = []
        for log in pastFoodLogs {
            let key = log.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if !seen.contains(key) && !key.isEmpty {
                seen.insert(key)
                unique.append(log)
            }
            if unique.count >= 6 { break }
        }
        return unique
    }
    
    private var activeStashItems: [SupplyItem] {
        stashSupplies.filter { $0.currentQuantity > 0 && $0.category != .equipment && $0.category != .recovery }
    }
    
    // Matched Pantry Items available to deduct (Part 2)
    private var matchedPantryItems: [(item: SupplyItem, deductAmount: Double, unit: String)] {
        var matches: [(item: SupplyItem, deductAmount: Double, unit: String)] = []
        var matchedIds = Set<UUID>()
        
        let isMatch: (String, String) -> Bool = { sourceLower, itemName in
            let iLower = itemName.lowercased()
            if iLower.contains(sourceLower) || sourceLower.contains(iLower) {
                return true
            }
            let keywordGroups: [[String]] = [
                ["chicken"],
                ["egg"],
                ["rice"],
                ["whey", "protein", "casein"],
                ["paneer", "cottage cheese"],
                ["oat"],
                ["milk"],
                ["bread", "roti", "chapati", "sourdough"],
                ["yogurt", "curd"],
                ["salmon", "tuna", "fish", "tilapia"],
                ["spinach", "palak", "greens"],
                ["broccoli"],
                ["tomato"],
                ["olive oil", "cooking oil", "coconut oil", "ghee", "butter"],
                ["peanut butter"],
                ["almond butter", "almond"],
                ["banana"],
                ["apple"],
                ["berr"],
                ["avocado"],
                ["sweet potato", "potato"]
            ]
            for group in keywordGroups {
                if group.contains(where: { sourceLower.contains($0) }) && group.contains(where: { iLower.contains($0) }) {
                    return true
                }
            }
            return false
        }
        
        // 1. Match from selected plate ingredients
        for plate in selectedIngredients {
            let ingName = plate.ingredient.name.lowercased()
            if let found = stashSupplies.first(where: {
                !matchedIds.contains($0.id) && $0.currentQuantity > 0 && isMatch(ingName, $0.name)
            }) {
                matchedIds.insert(found.id)
                let deduct = SupplyItem.defaultServingDeduction(for: found, quantityMultiplier: plate.quantity)
                matches.append((found, min(found.currentQuantity, deduct), found.unit))
            }
        }
        
        // 2. If plate is empty, match from mealName
        if matches.isEmpty && !mealName.isEmpty {
            let mName = mealName.lowercased()
            for item in stashSupplies where item.currentQuantity > 0 && !matchedIds.contains(item.id) {
                if isMatch(mName, item.name) {
                    matchedIds.insert(item.id)
                    let rawDeduct = SupplyItem.defaultServingDeduction(for: item)
                    matches.append((item, min(item.currentQuantity, rawDeduct), item.unit))
                }
            }
        }
        
        return matches
    }
    
    private func formatDeduct(_ val: Double) -> String {
        SupplyItem.formatQuantity(val)
    }
    
    // Comprehensive Real-World Food & Ingredient Database (Indian, Continental, Gym Favorites)
    private let kitchenPantry: [CookingIngredient] = [
        // PROTEIN SOURCES (Diverse: Shakes, Poultry, Seafood, Eggs, Vegetarian, Vegan)
        CookingIngredient(id: "whey_isolate", name: "Whey Protein Isolate", category: .protein, portionDesc: "1 scoop (30g)", proteinGrams: 27.0, carbsGrams: 1.0, fatGrams: 0.5, icon: "sparkles"),
        CookingIngredient(id: "whey_concentrate", name: "Whey Protein (Standard)", category: .protein, portionDesc: "1 scoop (32g)", proteinGrams: 24.0, carbsGrams: 3.0, fatGrams: 2.0, icon: "drop.fill"),
        CookingIngredient(id: "casein_protein", name: "Micellar Casein Protein", category: .protein, portionDesc: "1 scoop (32g)", proteinGrams: 24.0, carbsGrams: 2.5, fatGrams: 1.0, icon: "moon.stars.fill"),
        CookingIngredient(id: "plant_pea_protein", name: "Plant / Pea Protein", category: .protein, portionDesc: "1 scoop (33g)", proteinGrams: 25.0, carbsGrams: 2.0, fatGrams: 2.5, icon: "leaf.fill"),
        CookingIngredient(id: "chicken_breast", name: "Chicken Breast", category: .protein, portionDesc: "150g cooked", proteinGrams: 46.0, carbsGrams: 0.0, fatGrams: 5.0, icon: "flame.fill"),
        CookingIngredient(id: "chicken_thigh", name: "Chicken Thigh", category: .protein, portionDesc: "150g skinless", proteinGrams: 36.0, carbsGrams: 0.0, fatGrams: 12.0, icon: "flame"),
        CookingIngredient(id: "turkey_breast", name: "Turkey Breast", category: .protein, portionDesc: "150g roasted", proteinGrams: 44.0, carbsGrams: 0.0, fatGrams: 2.5, icon: "fork.knife"),
        CookingIngredient(id: "whole_eggs", name: "Whole Eggs", category: .protein, portionDesc: "2 large eggs", proteinGrams: 12.6, carbsGrams: 0.8, fatGrams: 9.9, icon: "circle.fill"),
        CookingIngredient(id: "egg_whites", name: "Egg Whites", category: .protein, portionDesc: "3 whites (100g)", proteinGrams: 11.0, carbsGrams: 0.7, fatGrams: 0.2, icon: "oval.portrait.fill"),
        CookingIngredient(id: "boiled_eggs", name: "Hard Boiled Eggs", category: .protein, portionDesc: "2 eggs", proteinGrams: 12.6, carbsGrams: 0.8, fatGrams: 9.9, icon: "circle.circle.fill"),
        CookingIngredient(id: "salmon", name: "Atlantic Salmon", category: .protein, portionDesc: "150g fillet", proteinGrams: 34.0, carbsGrams: 0.0, fatGrams: 18.0, icon: "water.waves"),
        CookingIngredient(id: "canned_tuna", name: "Canned Tuna in Water", category: .protein, portionDesc: "1 can (120g drained)", proteinGrams: 30.0, carbsGrams: 0.0, fatGrams: 1.0, icon: "fish.fill"),
        CookingIngredient(id: "tilapia_fish", name: "White Fish / Tilapia", category: .protein, portionDesc: "150g cooked", proteinGrams: 39.0, carbsGrams: 0.0, fatGrams: 3.5, icon: "fish"),
        CookingIngredient(id: "shrimp", name: "Shrimp / Prawns", category: .protein, portionDesc: "150g cooked", proteinGrams: 36.0, carbsGrams: 0.0, fatGrams: 2.0, icon: "waveform.path"),
        CookingIngredient(id: "lean_beef", name: "Lean Ground Beef (90/10)", category: .protein, portionDesc: "150g cooked", proteinGrams: 38.0, carbsGrams: 0.0, fatGrams: 15.0, icon: "scalemass.fill"),
        CookingIngredient(id: "sirloin_steak", name: "Sirloin Steak", category: .protein, portionDesc: "150g trimmed", proteinGrams: 42.0, carbsGrams: 0.0, fatGrams: 10.0, icon: "scalemass"),
        CookingIngredient(id: "paneer", name: "Paneer / Cottage Cheese", category: .protein, portionDesc: "100g", proteinGrams: 18.0, carbsGrams: 3.5, fatGrams: 14.0, icon: "square.fill"),
        CookingIngredient(id: "lowfat_paneer", name: "Low-Fat Paneer", category: .protein, portionDesc: "100g", proteinGrams: 25.0, carbsGrams: 4.0, fatGrams: 4.0, icon: "square.dashed"),
        CookingIngredient(id: "greek_yogurt", name: "Greek Yogurt (0% Fat)", category: .protein, portionDesc: "1 cup (170g)", proteinGrams: 17.0, carbsGrams: 6.0, fatGrams: 0.5, icon: "cup.and.saucer.fill"),
        CookingIngredient(id: "soy_chunks", name: "Soy Chunks (Nutrela)", category: .protein, portionDesc: "50g dry", proteinGrams: 26.0, carbsGrams: 17.0, fatGrams: 0.5, icon: "square.grid.2x2.fill"),
        CookingIngredient(id: "tofu", name: "Tofu (Firm)", category: .protein, portionDesc: "150g block", proteinGrams: 15.0, carbsGrams: 3.0, fatGrams: 8.0, icon: "cube.fill"),
        CookingIngredient(id: "tempeh", name: "Tempeh", category: .protein, portionDesc: "100g", proteinGrams: 19.0, carbsGrams: 9.0, fatGrams: 11.0, icon: "cube.transparent"),
        CookingIngredient(id: "yellow_dal", name: "Yellow Dal (Cooked)", category: .protein, portionDesc: "1 cup (200g)", proteinGrams: 14.0, carbsGrams: 36.0, fatGrams: 1.5, icon: "circle.grid.cross"),
        CookingIngredient(id: "chickpeas", name: "Chickpeas / Chole", category: .protein, portionDesc: "1 cup cooked (160g)", proteinGrams: 15.0, carbsGrams: 45.0, fatGrams: 4.0, icon: "circle.hexagongrid.fill"),
        CookingIngredient(id: "kidney_beans", name: "Kidney Beans / Rajma", category: .protein, portionDesc: "1 cup cooked (170g)", proteinGrams: 15.0, carbsGrams: 40.0, fatGrams: 1.0, icon: "capsule.fill"),
        CookingIngredient(id: "edamame", name: "Edamame Beans", category: .protein, portionDesc: "1 cup (155g)", proteinGrams: 18.0, carbsGrams: 14.0, fatGrams: 8.0, icon: "leaf.circle.fill"),
        
        // CARBS & GRAINS (Breads, Roti, Rice, Oats, Tubers, Fruits)
        CookingIngredient(id: "white_rice", name: "Cooked White Rice", category: .carbs, portionDesc: "1 cup (150g)", proteinGrams: 4.2, carbsGrams: 45.0, fatGrams: 0.5, icon: "leaf.fill"),
        CookingIngredient(id: "brown_rice", name: "Cooked Brown Rice", category: .carbs, portionDesc: "1 cup (150g)", proteinGrams: 5.0, carbsGrams: 45.0, fatGrams: 1.8, icon: "leaf.arrow.circlepath"),
        CookingIngredient(id: "roti_chapati", name: "Whole Wheat Roti / Chapati", category: .carbs, portionDesc: "2 rotis (60g)", proteinGrams: 6.2, carbsGrams: 30.0, fatGrams: 1.2, icon: "circle"),
        CookingIngredient(id: "wheat_bread", name: "Whole Wheat Bread", category: .carbs, portionDesc: "2 slices (60g)", proteinGrams: 8.0, carbsGrams: 26.0, fatGrams: 2.0, icon: "square.split.2x1.fill"),
        CookingIngredient(id: "sourdough", name: "Sourdough Bread", category: .carbs, portionDesc: "2 slices (65g)", proteinGrams: 7.0, carbsGrams: 32.0, fatGrams: 1.0, icon: "square.split.2x1"),
        CookingIngredient(id: "rolled_oats", name: "Rolled Oats", category: .carbs, portionDesc: "1/2 cup dry (40g)", proteinGrams: 5.0, carbsGrams: 27.0, fatGrams: 2.5, icon: "sun.max.fill"),
        CookingIngredient(id: "sweet_potato", name: "Sweet Potato", category: .carbs, portionDesc: "1 medium (150g)", proteinGrams: 2.0, carbsGrams: 33.0, fatGrams: 0.2, icon: "circle.circle.fill"),
        CookingIngredient(id: "boiled_potato", name: "Boiled / Baked Potato", category: .carbs, portionDesc: "1 medium (150g)", proteinGrams: 3.0, carbsGrams: 30.0, fatGrams: 0.2, icon: "circle.grid.cross.fill"),
        CookingIngredient(id: "cooked_pasta", name: "Cooked Pasta", category: .carbs, portionDesc: "1 cup (140g)", proteinGrams: 7.0, carbsGrams: 43.0, fatGrams: 1.2, icon: "line.3.horizontal"),
        CookingIngredient(id: "quinoa", name: "Cooked Quinoa", category: .carbs, portionDesc: "1 cup (185g)", proteinGrams: 8.0, carbsGrams: 39.0, fatGrams: 3.5, icon: "globe"),
        CookingIngredient(id: "banana", name: "Banana", category: .carbs, portionDesc: "1 medium", proteinGrams: 1.3, carbsGrams: 27.0, fatGrams: 0.3, icon: "moon.fill"),
        CookingIngredient(id: "apple", name: "Apple", category: .carbs, portionDesc: "1 medium", proteinGrams: 0.5, carbsGrams: 25.0, fatGrams: 0.3, icon: "heart.fill"),
        CookingIngredient(id: "berries", name: "Mixed Berries", category: .carbs, portionDesc: "1 cup (150g)", proteinGrams: 1.5, carbsGrams: 18.0, fatGrams: 0.8, icon: "bubbles.and.sparkles.fill"),
        CookingIngredient(id: "orange", name: "Orange", category: .carbs, portionDesc: "1 medium", proteinGrams: 1.2, carbsGrams: 15.0, fatGrams: 0.2, icon: "sun.min.fill"),
        CookingIngredient(id: "mango", name: "Mango Slices", category: .carbs, portionDesc: "1 cup (165g)", proteinGrams: 1.4, carbsGrams: 25.0, fatGrams: 0.6, icon: "leaf"),
        
        // FATS, OILS & DAIRY (Everyday Cooking Essentials)
        CookingIngredient(id: "olive_oil", name: "Olive / Cooking Oil", category: .fats, portionDesc: "1 tbsp (14g)", proteinGrams: 0.0, carbsGrams: 0.0, fatGrams: 14.0, icon: "drop.fill"),
        CookingIngredient(id: "ghee", name: "Ghee / Desi Ghee", category: .fats, portionDesc: "1 tbsp (14g)", proteinGrams: 0.0, carbsGrams: 0.0, fatGrams: 14.0, icon: "flame.circle.fill"),
        CookingIngredient(id: "butter", name: "Butter", category: .fats, portionDesc: "1 tbsp (14g)", proteinGrams: 0.1, carbsGrams: 0.0, fatGrams: 12.0, icon: "square.fill"),
        CookingIngredient(id: "coconut_oil", name: "Coconut Oil", category: .fats, portionDesc: "1 tbsp (14g)", proteinGrams: 0.0, carbsGrams: 0.0, fatGrams: 14.0, icon: "circle.slash"),
        CookingIngredient(id: "peanut_butter", name: "Peanut Butter", category: .fats, portionDesc: "1 tbsp (16g)", proteinGrams: 4.0, carbsGrams: 3.5, fatGrams: 8.0, icon: "oval.fill"),
        CookingIngredient(id: "almond_butter", name: "Almond Butter", category: .fats, portionDesc: "1 tbsp (16g)", proteinGrams: 3.4, carbsGrams: 3.0, fatGrams: 9.0, icon: "oval"),
        CookingIngredient(id: "almonds", name: "Raw Almonds", category: .fats, portionDesc: "Handful (28g)", proteinGrams: 6.0, carbsGrams: 6.0, fatGrams: 14.0, icon: "diamond.fill"),
        CookingIngredient(id: "walnuts", name: "Walnuts", category: .fats, portionDesc: "Handful (28g)", proteinGrams: 4.3, carbsGrams: 3.9, fatGrams: 18.5, icon: "diamond"),
        CookingIngredient(id: "chia_seeds", name: "Chia Seeds", category: .fats, portionDesc: "1 tbsp (12g)", proteinGrams: 2.0, carbsGrams: 5.0, fatGrams: 4.0, icon: "ellipsis"),
        CookingIngredient(id: "avocado", name: "Avocado", category: .fats, portionDesc: "1/2 avocado (75g)", proteinGrams: 1.5, carbsGrams: 6.0, fatGrams: 11.0, icon: "globe.americas.fill"),
        CookingIngredient(id: "whole_milk", name: "Whole Milk", category: .fats, portionDesc: "1 glass (240ml)", proteinGrams: 8.0, carbsGrams: 12.0, fatGrams: 8.0, icon: "cup.and.saucer.fill"),
        CookingIngredient(id: "toned_milk", name: "Toned / 2% Milk", category: .fats, portionDesc: "1 glass (240ml)", proteinGrams: 8.0, carbsGrams: 12.0, fatGrams: 4.5, icon: "cup.and.saucer"),
        CookingIngredient(id: "almond_milk", name: "Almond Milk (Unsweetened)", category: .fats, portionDesc: "1 glass (240ml)", proteinGrams: 1.0, carbsGrams: 1.0, fatGrams: 2.5, icon: "drop"),
        CookingIngredient(id: "cheese_slice", name: "Cheddar / Cheese Slice", category: .fats, portionDesc: "1 slice (28g)", proteinGrams: 7.0, carbsGrams: 1.0, fatGrams: 9.0, icon: "square.split.bottomrightquarter.fill"),
        
        // VEGGIES & FIBERS
        CookingIngredient(id: "broccoli", name: "Steamed Broccoli", category: .veggies, portionDesc: "1 cup (90g)", proteinGrams: 2.5, carbsGrams: 6.0, fatGrams: 0.3, icon: "tree.fill"),
        CookingIngredient(id: "spinach", name: "Spinach & Greens", category: .veggies, portionDesc: "2 cups (60g)", proteinGrams: 2.0, carbsGrams: 2.0, fatGrams: 0.2, icon: "leaf.arrow.triangle.circlepath"),
        CookingIngredient(id: "tomato", name: "Tomatoes", category: .veggies, portionDesc: "1 medium (120g)", proteinGrams: 1.1, carbsGrams: 4.8, fatGrams: 0.2, icon: "circle.circle"),
        CookingIngredient(id: "cucumber", name: "Cucumber", category: .veggies, portionDesc: "1 cup sliced (100g)", proteinGrams: 0.7, carbsGrams: 3.6, fatGrams: 0.1, icon: "circle.dotted"),
        CookingIngredient(id: "mushrooms", name: "Sautéed Mushrooms", category: .veggies, portionDesc: "1 cup (70g)", proteinGrams: 2.2, carbsGrams: 2.3, fatGrams: 0.2, icon: "cloud.fill"),
        CookingIngredient(id: "bell_peppers", name: "Bell Peppers (Capsicum)", category: .veggies, portionDesc: "1 cup (100g)", proteinGrams: 1.0, carbsGrams: 6.0, fatGrams: 0.3, icon: "shield.fill")
    ]
    
    // Quick Pre-Cooked Balanced Meals (Populates Ingredients in 1 Tap)
    private struct PresetCombo: Identifiable {
        let id: String
        let title: String
        let ingredientIds: [(id: String, qty: Double)]
    }
    
    private let popularCombos: [PresetCombo] = [
        PresetCombo(id: "chicken_rice", title: "Chicken & Rice Bowl", ingredientIds: [("chicken_breast", 1.0), ("white_rice", 1.0), ("olive_oil", 0.5), ("broccoli", 1.0)]),
        PresetCombo(id: "roti_paneer", title: "Roti & Paneer Curry", ingredientIds: [("roti_chapati", 1.0), ("paneer", 1.0), ("ghee", 0.5), ("tomato", 1.0)]),
        PresetCombo(id: "eggs_toast", title: "3 Eggs & Toast with Butter", ingredientIds: [("whole_eggs", 1.5), ("wheat_bread", 1.0), ("butter", 0.75)]),
        PresetCombo(id: "protein_oats", title: "Protein Oats & Peanut Butter", ingredientIds: [("rolled_oats", 1.0), ("whey_isolate", 1.0), ("peanut_butter", 1.0), ("banana", 0.5)]),
        PresetCombo(id: "dal_rice", title: "Yellow Dal & Basmati Rice", ingredientIds: [("yellow_dal", 1.0), ("white_rice", 1.0), ("ghee", 0.5)]),
        PresetCombo(id: "salmon_plate", title: "Salmon & Sweet Potato", ingredientIds: [("salmon", 1.0), ("sweet_potato", 1.0), ("olive_oil", 0.5), ("spinach", 1.0)]),
        PresetCombo(id: "whey_smoothie", title: "Whey Protein Shake", ingredientIds: [("whey_isolate", 1.0), ("whole_milk", 1.0), ("banana", 1.0)]),
        PresetCombo(id: "steak_potato", title: "Steak & Baked Potato", ingredientIds: [("lean_beef", 1.0), ("boiled_potato", 1.0), ("butter", 1.0)])
    ]
    
    public init(initialMealType: MealType = .breakfast) {
        _mealType = State(initialValue: initialMealType)
    }
    
    public init(
        initialMealType: MealType = .breakfast,
        name: String = "",
        calories: Int = 0,
        protein: Double = 0,
        carbs: Double = 0,
        fat: Double = 0
    ) {
        _mealType = State(initialValue: initialMealType)
        _mealName = State(initialValue: name)
        if calories > 0 || protein > 0 {
            _manualOverrideActive = State(initialValue: true)
            _manualCaloriesString = State(initialValue: "\(calories)")
            _manualProteinString = State(initialValue: "\(Int(protein))")
            _manualCarbsString = State(initialValue: "\(Int(carbs))")
            _manualFatString = State(initialValue: "\(Int(fat))")
        }
    }
    
    // Aggregated Totals
    private var totalProtein: Double {
        if manualOverrideActive, let parsed = Double(manualProteinString.trimmingCharacters(in: .whitespaces)) {
            return min(500.0, max(0.0, parsed))
        }
        return selectedIngredients.reduce(0.0) { $0 + $1.itemProtein }
    }
    
    private var totalCarbs: Double {
        if manualOverrideActive, let parsed = Double(manualCarbsString.trimmingCharacters(in: .whitespaces)) {
            return min(1000.0, max(0.0, parsed))
        }
        return selectedIngredients.reduce(0.0) { $0 + $1.itemCarbs }
    }
    
    private var totalFat: Double {
        if manualOverrideActive, let parsed = Double(manualFatString.trimmingCharacters(in: .whitespaces)) {
            return min(300.0, max(0.0, parsed))
        }
        return selectedIngredients.reduce(0.0) { $0 + $1.itemFat }
    }
    
    private var calculatedCalories: Int {
        if manualOverrideActive, let parsed = Int(manualCaloriesString.trimmingCharacters(in: .whitespaces)) {
            return min(10000, max(0, parsed))
        }
        let total = (totalProtein * 4.0) + (totalCarbs * 4.0) + (totalFat * 9.0)
        return Int(total.rounded())
    }
    
    // Excess / Duplicate Consumption Warning Logic
    private var excessItem: SelectedPlateItem? {
        selectedIngredients.first(where: { $0.quantity >= 3.0 })
    }
    
    private var isExcessiveIntake: Bool {
        excessItem != nil || totalProtein > 75.0 || calculatedCalories > 1350
    }
    
    private var filteredPantry: [CookingIngredient] {
        if !ingredientSearch.trimmingCharacters(in: .whitespaces).isEmpty {
            return kitchenPantry.filter {
                $0.name.localizedCaseInsensitiveContains(ingredientSearch) ||
                $0.portionDesc.localizedCaseInsensitiveContains(ingredientSearch)
            }
        }
        return kitchenPantry.filter { $0.category == activeCategory }
    }
    
    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.md) {
                    // Category Picker (Breakfast / Lunch / Dinner / Snacks)
                    categoryPicker
                    
                    // Live Computed Nutrition Header Card (Auto 4/4/9 Calculation)
                    liveNutritionHeader
                    
                    // Excess / Duplicate Tap Warning Banner
                    if isExcessiveIntake {
                        excessWarningBanner
                    }
                    
                    // Popular Combos (1-Tap Auto-Add)
                    popularCombosSection
                    
                    // User's Active Plate / Ingredients Added
                    activePlateSection
                    
                    // Pantry Deduction Card (Part 2)
                    pantryDeductionSection
                    
                    // Kitchen Pantry & Ingredient Selector ("I cooked / had this")
                    ingredientPantrySection
                    
                    // Optional Manual Macro Adjustment Accordion
                    manualMacroAdjustmentSection
                }
                .padding(.horizontal, Spacing.md)
                .padding(.top, Spacing.xs)
                .padding(.bottom, 60)
            }
            .scrollDismissesKeyboard(.immediately)
            .dismissKeyboardOnTap()
            .navigationTitle("Log Meal & Cooking")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save Meal") {
                        handleSaveTapped()
                    }
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(calculatedCalories > 0 ? SectionTheme.nutrition.accentColor : Color.gray)
                    .disabled(calculatedCalories <= 0)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        hideKeyboard()
                    }
                    .font(.system(size: 14, weight: .bold))
                }
            }
            .alert("High Intake Warning ⚠️", isPresented: $showingExcessConfirmationAlert) {
                Button("Log Anyway", role: .none) {
                    saveMeal()
                }
                Button("Review & Edit", role: .cancel) {}
            } message: {
                if let ex = excessItem {
                    Text("You're logging \(formatMultiplier(ex.quantity)) servings of \(ex.ingredient.name). If you clicked by mistake, please adjust before saving.")
                } else {
                    Text("This meal contains \(Int(totalProtein))g protein and \(calculatedCalories) kcal. Did you click duplicate items by mistake?")
                }
            }
            .onAppear {
                if ProcessInfo.processInfo.arguments.contains("-testPantryDeductMeal") && selectedIngredients.isEmpty {
                    if let combo = popularCombos.first(where: { $0.id == "chicken_rice" }) {
                        applyCombo(combo)
                    }
                }
                if ProcessInfo.processInfo.arguments.contains("-testExcessMeal") && selectedIngredients.isEmpty {
                    if let whey = kitchenPantry.first(where: { $0.id == "whey_isolate" }) {
                        selectedIngredients.append(SelectedPlateItem(ingredient: whey, quantity: 4.0))
                        mealName = "Whey Protein Shake"
                    }
                }
            }
        }
    }
    
    // MARK: - Category Picker
    private var categoryPicker: some View {
        Picker("Category", selection: $mealType) {
            ForEach(MealType.allCases, id: \.self) { type in
                Label(type.rawValue, systemImage: type.iconName).tag(type)
            }
        }
        .pickerStyle(.segmented)
        .padding(.vertical, 4)
    }
    
    // MARK: - Live Computed Nutrition Header
    private var liveNutritionHeader: some View {
        VStack(spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("TOTAL CALCULATED NUTRITION")
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .foregroundStyle(SectionTheme.nutrition.accentColor)
                        .tracking(1.2)
                    
                    TextField("Meal Name (e.g. Chicken & Rice)", text: $mealName)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 0) {
                    Text("\(calculatedCalories)")
                        .font(.system(size: 32, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                    Text("kcal")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(SectionTheme.nutrition.accentColor)
                }
            }
            
            Divider().background(Color.white.opacity(0.1))
            
            // 3-Macro Glowing Pills
            HStack(spacing: 8) {
                macroPill(label: "PROTEIN", amount: totalProtein, color: .red, formula: "4 kcal/g")
                macroPill(label: "CARBS", amount: totalCarbs, color: .orange, formula: "4 kcal/g")
                macroPill(label: "FATS", amount: totalFat, color: .yellow, formula: "9 kcal/g")
            }
        }
        .padding(Spacing.md)
        .layeredGlass(accent: SectionTheme.nutrition.accentColor, cornerRadius: CornerRadius.md)
    }
    
    private func macroPill(label: String, amount: Double, color: Color, formula: String) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 9, weight: .black, design: .rounded))
                .foregroundStyle(color.opacity(0.9))
            Text("\(Int(amount)) g")
                .font(.system(size: 16, weight: .black, design: .rounded))
                .foregroundStyle(.white)
            Text(formula)
                .font(.system(size: 8, weight: .medium, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.45))
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(color.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
        .overlay(
            RoundedRectangle(cornerRadius: 10)
                .stroke(color.opacity(0.3), lineWidth: 1)
        )
    }
    
    // MARK: - Excess Warning Banner
    private var excessWarningBanner: some View {
        HStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(Color.yellow)
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Potential Excess or Accidental Tap")
                    .font(.system(size: 12, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                if let ex = excessItem {
                    Text("You've added \(formatMultiplier(ex.quantity))× \(ex.ingredient.name). If you clicked multiple times by mistake, tap to fix.")
                        .font(.system(size: 10, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.75))
                } else {
                    Text("Total is \(Int(totalProtein))g protein & \(calculatedCalories) kcal in one sitting. Please verify this portion.")
                        .font(.system(size: 10, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.75))
                }
            }
            Spacer()
            
            if let ex = excessItem {
                Button("Keep 1×") {
                    if let idx = selectedIngredients.firstIndex(where: { $0.ingredient.id == ex.ingredient.id }) {
                        selectedIngredients[idx].quantity = 1.0
                        updateDefaultMealNameIfNeeded()
                        HapticFeedbackManager.shared.lightImpact()
                    }
                }
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(Color.yellow.opacity(0.2), in: Capsule())
                .foregroundStyle(Color.yellow)
            }
        }
        .padding(10)
        .background(Color.yellow.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.yellow.opacity(0.35), lineWidth: 1))
    }
    
    // MARK: - Recent Meals & Stash Section
    private var popularCombosSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            // 1. User's Actual Recent Logged Meals (1-Tap Re-log)
            if !distinctRecentMeals.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 4) {
                        Image(systemName: "clock.arrow.circlepath")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(SectionTheme.nutrition.accentColor)
                        Text("RECENT & FREQUENT MEALS (1-TAP AUTO-FILL)")
                            .font(.system(size: 10, weight: .black, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.75))
                            .tracking(1.0)
                    }
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(distinctRecentMeals) { meal in
                                Button {
                                    mealName = meal.name
                                    manualOverrideActive = true
                                    manualCaloriesString = "\(meal.calories)"
                                    manualProteinString = "\(Int(meal.proteinGrams))"
                                    manualCarbsString = "\(Int(meal.carbsGrams))"
                                    manualFatString = "\(Int(meal.fatGrams))"
                                    selectedIngredients.removeAll()
                                    HapticFeedbackManager.shared.lightImpact()
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: "repeat")
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundStyle(SectionTheme.nutrition.accentColor)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(meal.name)
                                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                                .foregroundStyle(.white)
                                            Text("\(meal.calories) kcal • \(Int(meal.proteinGrams))g P")
                                                .font(.system(size: 9, design: .rounded))
                                                .foregroundStyle(Color.white.opacity(0.6))
                                        }
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.12), lineWidth: 1))
                                }
                            }
                        }
                    }
                }
            }
            
            // 2. User's Active Stash Items (Synced in Real-Time; Hidden if Stash is Empty)
            if !activeStashItems.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 4) {
                        Image(systemName: "cross.vial.fill")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Color.cyan)
                        Text("FROM YOUR STASH INVENTORY")
                            .font(.system(size: 10, weight: .black, design: .rounded))
                            .foregroundStyle(Color.cyan.opacity(0.85))
                            .tracking(1.0)
                    }
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(activeStashItems) { item in
                                let resolvedIng = ingredient(forStashItem: item)
                                Button {
                                    addIngredient(resolvedIng)
                                } label: {
                                    HStack(spacing: 6) {
                                        Image(systemName: item.category.icon)
                                            .font(.system(size: 10, weight: .bold))
                                            .foregroundStyle(Color.cyan)
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(stashChipTitle(for: item))
                                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                                .foregroundStyle(.white)
                                                .lineLimit(1)
                                            Text("\(formatDeduct(item.currentQuantity)) \(item.unit) • \(resolvedIng.calories) kcal • \(Int(resolvedIng.proteinGrams))g P")
                                                .font(.system(size: 9, design: .rounded))
                                                .foregroundStyle(Color.white.opacity(0.6))
                                                .lineLimit(1)
                                        }
                                    }
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 7)
                                    .background(Color.cyan.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.cyan.opacity(0.25), lineWidth: 1))
                                }
                            }
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - Active Plate Section
    private var activePlateSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("INGREDIENTS IN THIS MEAL (\(selectedIngredients.count))")
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.7))
                    .tracking(1.0)
                Spacer()
                if !selectedIngredients.isEmpty {
                    Button("Clear All") {
                        selectedIngredients.removeAll()
                        clearManualOverrides()
                        mealName = ""
                    }
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.red.opacity(0.8))
                }
            }
            
            if selectedIngredients.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "fork.knife.circle")
                        .font(.system(size: 24))
                        .foregroundStyle(SectionTheme.nutrition.accentColor.opacity(0.6))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("No ingredients added yet")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("Search or tap items below to calculate macros automatically.")
                            .font(.system(size: 11, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.6))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(Spacing.md)
                .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: CornerRadius.md))
            } else {
                VStack(spacing: 6) {
                    ForEach(selectedIngredients) { item in
                        HStack(spacing: 10) {
                            Image(systemName: item.ingredient.icon)
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(categoryColor(item.ingredient.category))
                                .frame(width: 24)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.ingredient.name)
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                Text("\(formatMultiplier(item.quantity)) × \(item.ingredient.portionDesc) • \(item.itemCalories) kcal")
                                    .font(.system(size: 10, weight: .medium, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.6))
                            }
                            
                            Spacer()
                            
                            // Stepper [-] [+]
                            HStack(spacing: 6) {
                                Button {
                                    adjustItemQuantity(item.ingredient.id, delta: -0.5)
                                } label: {
                                    Image(systemName: "minus")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(.white)
                                        .frame(width: 24, height: 24)
                                        .background(Color.white.opacity(0.12), in: Circle())
                                }
                                
                                Text(formatMultiplier(item.quantity))
                                    .font(.system(size: 12, weight: .black, design: .rounded))
                                    .foregroundStyle(item.quantity >= 3.0 ? Color.yellow : .white)
                                    .frame(minWidth: 26)
                                
                                Button {
                                    adjustItemQuantity(item.ingredient.id, delta: 0.5)
                                } label: {
                                    Image(systemName: "plus")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(.white)
                                        .frame(width: 24, height: 24)
                                        .background(SectionTheme.nutrition.accentColor, in: Circle())
                                        .foregroundStyle(.black)
                                }
                                
                                Button {
                                    removeItem(item.ingredient.id)
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(Color.red.opacity(0.7))
                                        .frame(width: 20, height: 20)
                                }
                                .padding(.leading, 4)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
                    }
                }
            }
        }
    }
    
    // MARK: - Kitchen Pantry & Ingredient Selector
    private var ingredientPantrySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("TAP INGREDIENTS YOU COOKED / ATE")
                .font(.system(size: 10, weight: .black, design: .rounded))
                .foregroundStyle(SectionTheme.nutrition.accentColor)
                .tracking(1.0)
            
            // Search Bar
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.white.opacity(0.4))
                TextField("Search eggs, chicken, roti, paneer, dal, rice, ghee...", text: $ingredientSearch)
                    .font(.system(size: 13, design: .rounded))
                if !ingredientSearch.isEmpty {
                    Button {
                        ingredientSearch = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 12))
                            .foregroundStyle(Color.white.opacity(0.5))
                    }
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 10))
            
            // Category Tabs (when not searching)
            if ingredientSearch.isEmpty {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(CookingIngredient.IngredientCategory.allCases, id: \.self) { cat in
                            let isSelected = activeCategory == cat
                            Button {
                                activeCategory = cat
                            } label: {
                                Text(cat.rawValue)
                                    .font(.system(size: 11, weight: isSelected ? .bold : .medium, design: .rounded))
                                    .foregroundStyle(isSelected ? .black : .white)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule().fill(isSelected ? SectionTheme.nutrition.accentColor : Color.white.opacity(0.08))
                                    )
                            }
                        }
                    }
                }
            }
            
            // Grid of Ingredients to tap
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(filteredPantry) { food in
                    let isAlreadyAdded = selectedIngredients.contains(where: { $0.ingredient.id == food.id })
                    Button {
                        addIngredient(food)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: isAlreadyAdded ? "checkmark.circle.fill" : "plus.circle.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(isAlreadyAdded ? Color.green : SectionTheme.nutrition.accentColor)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text(food.name)
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                Text("\(food.portionDesc) • \(food.calories) kcal")
                                    .font(.system(size: 9, weight: .medium, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.55))
                                    .lineLimit(1)
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 9)
                        .background(isAlreadyAdded ? SectionTheme.nutrition.accentColor.opacity(0.15) : Color.white.opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10)
                                .stroke(isAlreadyAdded ? SectionTheme.nutrition.accentColor.opacity(0.4) : Color.white.opacity(0.08), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
    
    // MARK: - Optional Manual Macro Adjustment Accordion
    private var manualMacroAdjustmentSection: some View {
        DisclosureGroup(
            isExpanded: $manualOverrideActive,
            content: {
                VStack(spacing: 10) {
                    Text("Optionally fine-tune raw grams or packaged food label values.")
                        .font(.system(size: 11, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.6))
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    HStack(spacing: 8) {
                        manualMacroField(label: "Calories", val: $manualCaloriesString, unit: "kcal")
                        manualMacroField(label: "Protein", val: $manualProteinString, unit: "g")
                        manualMacroField(label: "Carbs", val: $manualCarbsString, unit: "g")
                        manualMacroField(label: "Fat", val: $manualFatString, unit: "g")
                    }
                }
                .padding(.top, 6)
            },
            label: {
                HStack(spacing: 6) {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(SectionTheme.nutrition.accentColor)
                    Text("MANUAL MACRO OVERRIDE")
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.7))
                        .tracking(1.0)
                }
            }
        )
        .padding(Spacing.sm)
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
    }
    
    private func manualMacroField(label: String, val: Binding<String>, unit: String) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.6))
            TextField("0", text: val)
                .keyboardType(.decimalPad)
                .multilineTextAlignment(.center)
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .padding(.vertical, 4)
                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 6))
            Text(unit)
                .font(.system(size: 8, weight: .medium, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.4))
        }
    }
    
    // MARK: - Actions
    private func ingredient(forStashItem item: SupplyItem) -> CookingIngredient {
        let lower = item.name.lowercased()
        if let exact = kitchenPantry.first(where: { $0.name.localizedCaseInsensitiveCompare(item.name) == .orderedSame }) {
            return exact
        }
        if lower.contains("whey") || lower.contains("protein") {
            if let whey = kitchenPantry.first(where: { $0.id == "whey_isolate" }) {
                return whey
            }
        }
        if let keywordMatch = kitchenPantry.first(where: { ing in
            let ingLower = ing.name.lowercased()
            return (lower.contains("chicken") && ingLower.contains("chicken")) ||
                (lower.contains("egg") && ing.id == "whole_eggs") ||
                (lower.contains("salmon") && ing.id == "salmon") ||
                (lower.contains("brown rice") && ing.id == "brown_rice") ||
                (lower.contains("rice") && ing.id == "white_rice") ||
                (lower.contains("oat") && ing.id == "rolled_oats") ||
                (lower.contains("whole milk") && ing.id == "whole_milk") ||
                (lower.contains("milk") && ing.id == "toned_milk") ||
                (lower.contains("low-fat paneer") && ing.id == "lowfat_paneer") ||
                (lower.contains("paneer") && ing.id == "paneer") ||
                (lower.contains("greek yogurt") && ing.id == "greek_yogurt") ||
                (lower.contains("spinach") && ing.id == "spinach") ||
                (lower.contains("olive oil") && ing.id == "olive_oil") ||
                (lower.contains("ghee") && ing.id == "ghee") ||
                (lower.contains("peanut butter") && ing.id == "peanut_butter") ||
                (lower.contains("banana") && ing.id == "banana")
        }) {
            return keywordMatch
        }
        
        let mappedCategory: CookingIngredient.IngredientCategory
        switch item.category {
        case .meatAndEggs, .supplement: mappedCategory = .protein
        case .grainsAndFlour, .fruit, .snacks: mappedCategory = .carbs
        case .oilsAndSpices, .dairy: mappedCategory = .fats
        default: mappedCategory = .veggies
        }
        let portionText = item.unit == "eggs" ? "2 eggs" : (item.unit == "scoops" ? "1 scoop" : "1 serving")
        return CookingIngredient(
            id: "stash_\(item.id.uuidString)",
            name: item.name,
            category: mappedCategory,
            portionDesc: portionText,
            proteinGrams: max(0, item.proteinPerServing),
            carbsGrams: max(0, item.carbsPerServing),
            fatGrams: max(0, item.fatPerServing),
            icon: item.category.icon
        )
    }
    
    private func stashChipTitle(for item: SupplyItem) -> String {
        if item.unit == "scoops" {
            return "1 Scoop \(item.name)"
        }
        if item.unit == "L" || item.unit == "ml" {
            return "1 Glass \(item.name)"
        }
        if item.unit == "eggs" {
            return "2 Eggs"
        }
        return "1 Serving \(item.name)"
    }
    
    private func clearManualOverrides() {
        manualOverrideActive = false
        manualCaloriesString = ""
        manualProteinString = ""
        manualCarbsString = ""
        manualFatString = ""
    }
    
    private func addIngredient(_ food: CookingIngredient) {
        clearManualOverrides()
        if let idx = selectedIngredients.firstIndex(where: { $0.ingredient.id == food.id }) {
            selectedIngredients[idx].quantity += 0.5
        } else {
            selectedIngredients.append(SelectedPlateItem(ingredient: food, quantity: 1.0))
        }
        updateDefaultMealNameIfNeeded()
        HapticFeedbackManager.shared.lightImpact()
    }
    
    private func adjustItemQuantity(_ id: String, delta: Double) {
        clearManualOverrides()
        guard let idx = selectedIngredients.firstIndex(where: { $0.ingredient.id == id }) else { return }
        let newQty = selectedIngredients[idx].quantity + delta
        if newQty <= 0.2 {
            selectedIngredients.remove(at: idx)
        } else {
            selectedIngredients[idx].quantity = newQty
        }
        updateDefaultMealNameIfNeeded()
        HapticFeedbackManager.shared.selection()
    }
    
    private func removeItem(_ id: String) {
        clearManualOverrides()
        selectedIngredients.removeAll(where: { $0.ingredient.id == id })
        updateDefaultMealNameIfNeeded()
        HapticFeedbackManager.shared.lightImpact()
    }
    
    private func applyCombo(_ combo: PresetCombo) {
        clearManualOverrides()
        selectedIngredients.removeAll()
        for item in combo.ingredientIds {
            if let food = kitchenPantry.first(where: { $0.id == item.id }) {
                selectedIngredients.append(SelectedPlateItem(ingredient: food, quantity: item.qty))
            }
        }
        mealName = combo.title
        HapticFeedbackManager.shared.success()
    }
    
    private func updateDefaultMealNameIfNeeded() {
        if mealName.isEmpty || popularCombos.contains(where: { $0.title == mealName }) {
            if selectedIngredients.count == 1 {
                mealName = selectedIngredients[0].ingredient.name
            } else if selectedIngredients.count == 2 {
                mealName = "\(selectedIngredients[0].ingredient.name) & \(selectedIngredients[1].ingredient.name)"
            } else if selectedIngredients.count > 2 {
                mealName = "\(selectedIngredients[0].ingredient.name), \(selectedIngredients[1].ingredient.name) Bowl"
            }
        }
    }
    
    private func formatMultiplier(_ q: Double) -> String {
        if q == q.rounded() {
            return "\(Int(q))"
        } else {
            return String(format: "%.1f", q)
        }
    }
    
    private func categoryColor(_ cat: CookingIngredient.IngredientCategory) -> Color {
        switch cat {
        case .protein: return .red
        case .carbs: return .orange
        case .fats: return .yellow
        case .veggies: return .green
        }
    }
    
    // MARK: - Pantry Deduction Section (Part 2)
    private var pantryDeductionSection: some View {
        Group {
            if !matchedPantryItems.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "cabinet.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color(hex: "#73F233"))
                        Text("USE UP PANTRY ITEMS")
                            .font(.system(size: 10, weight: .black, design: .rounded))
                            .foregroundStyle(Color(hex: "#73F233"))
                            .tracking(1.0)
                        Spacer()
                        Toggle("", isOn: $deductFromPantry)
                            .labelsHidden()
                            .tint(Color(hex: "#73F233"))
                    }
                    
                    if deductFromPantry {
                        VStack(alignment: .leading, spacing: 5) {
                            Text("Will deduct used ingredients from your pantry:")
                                .font(.system(size: 11, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.6))
                            
                            ForEach(matchedPantryItems, id: \.item.id) { match in
                                HStack {
                                    Image(systemName: match.item.category.icon)
                                        .foregroundStyle(Color.cyan)
                                        .font(.system(size: 12))
                                    Text(match.item.name)
                                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                                        .foregroundStyle(.white)
                                    Spacer()
                                    Text("-\(formatDeduct(match.deductAmount)) \(match.unit)")
                                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                                        .foregroundStyle(Color.yellow)
                                    Text("(\(formatDeduct(match.item.currentQuantity)) in \(match.item.storageLocation.rawValue))")
                                        .font(.system(size: 10, design: .rounded))
                                        .foregroundStyle(Color.white.opacity(0.5))
                                }
                                .padding(.vertical, 2)
                            }
                        }
                    }
                }
                .padding(Spacing.sm)
                .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(hex: "#73F233").opacity(0.3), lineWidth: 1))
            }
        }
    }
    
    private func handleSaveTapped() {
        hideKeyboard()
        if isExcessiveIntake {
            showingExcessConfirmationAlert = true
        } else {
            saveMeal()
        }
    }
    
    private func saveMeal() {
        var finalName = mealName.trimmingCharacters(in: .whitespaces)
        if finalName.isEmpty {
            finalName = "\(mealType.rawValue) Meal"
        }
        
        let newLog = FoodLog(
            name: finalName,
            mealType: mealType,
            calories: calculatedCalories,
            proteinGrams: totalProtein,
            carbsGrams: totalCarbs,
            fatGrams: totalFat,
            timestamp: Date()
        )
        
        modelContext.insert(newLog)
        
        // Deduct from matched pantry items if user allowed
        if deductFromPantry && !matchedPantryItems.isEmpty {
            for match in matchedPantryItems {
                match.item.consume(amount: match.deductAmount)
            }
        }
        
        guard modelContext.safeSave(actionDescription: "logging meal") else { return }
        
        let toneString = UserDefaults.standard.string(forKey: "emberPersonalityTone") ?? "Encouraging"
        let tone = PersonalityTone(rawValue: toneString) ?? .encouraging
        let reaction = EmberReactionService.shared.reactToMeal(
            name: finalName,
            protein: totalProtein,
            calories: calculatedCalories,
            tone: tone
        )
        AppFeedbackService.shared.showSuccess(reaction)
        HapticFeedbackManager.shared.success()
        dismiss()
    }
}
