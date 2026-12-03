import Foundation

public struct ParsedPantryItem: Identifiable, Hashable {
    public var id = UUID()
    public var name: String
    public var quantity: Double
    public var unit: String
    public var category: SupplyCategory
    public var storageLocation: StorageLocation
    public var proteinPerServing: Double
    public var carbsPerServing: Double
    public var fatPerServing: Double
    public var caloriesPerServing: Int
    public var restockThreshold: Double
    public var notes: String
    
    public init(
        name: String,
        quantity: Double,
        unit: String,
        category: SupplyCategory,
        storageLocation: StorageLocation,
        proteinPerServing: Double = 0,
        carbsPerServing: Double = 0,
        fatPerServing: Double = 0,
        caloriesPerServing: Int = 0,
        restockThreshold: Double = 1.0,
        notes: String = "Added via Pantry Haul"
    ) {
        self.name = name
        self.quantity = quantity
        self.unit = unit
        self.category = category
        self.storageLocation = storageLocation
        self.proteinPerServing = proteinPerServing
        self.carbsPerServing = carbsPerServing
        self.fatPerServing = fatPerServing
        self.caloriesPerServing = caloriesPerServing > 0 ? caloriesPerServing : Int(round((proteinPerServing * 4.0) + (carbsPerServing * 4.0) + (fatPerServing * 9.0)))
        self.restockThreshold = restockThreshold
        self.notes = notes
    }
}

public struct PantryNLPParser {
    
    /// Parses a conversational shopping sentence such as:
    /// "bought 1 kg chicken and 6 eggs" or "got 500g paneer, 2 liters milk, and 1kg rice"
    public static func parseGrocerySentence(_ input: String) -> [ParsedPantryItem] {
        var text = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return [] }
        
        // Remove conversational prefixes
        let prefixes = [
            "bought", "got", "purchased", "added", "picked up",
            "i have", "i bought", "we bought", "i got", "haul:",
            "pantry:", "groceries:", "grocery haul:"
        ]
        let lower = text.lowercased()
        for prefix in prefixes {
            if lower.hasPrefix(prefix) {
                text = String(text.dropFirst(prefix.count)).trimmingCharacters(in: .whitespacesAndNewlines)
                break
            }
        }
        
        // Split by item separators: " and ", " + ", " & ", ",", ";"
        let delimiters = CharacterSet(charactersIn: ",;+")
        var segments = text.components(separatedBy: delimiters)
            .flatMap { $0.components(separatedBy: " and ") }
            .flatMap { $0.components(separatedBy: " & ") }
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        
        var results: [ParsedPantryItem] = []
        for segment in segments {
            if let item = parseSegment(segment) {
                results.append(item)
            }
        }
        
        return results
    }
    
    private static func parseSegment(_ raw: String) -> ParsedPantryItem? {
        let cleaned = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return nil }
        
        // Regex to capture: [number or fraction] [optional unit] [food name]
        // Examples: "1 kg chicken", "6 eggs", "500g paneer", "2 cartons of milk", "chicken breast"
        let pattern = #"^(?:(\d+(?:\.\d+)?|\bhalf\b|\ba\b|\bone\b|\btwo\b|\bthree\b|\bfour\b|\bsix\b|\bdozen\b)\s*)?([a-zA-Z]+(?:\s*(?:of))?)?\s*(.*)$"#
        
        var parsedQty: Double = 1.0
        var parsedUnit: String = "servings"
        var parsedName: String = cleaned
        
        if let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive),
           let match = regex.firstMatch(in: cleaned, range: NSRange(cleaned.startIndex..., in: cleaned)) {
            
            if let qtyRange = Range(match.range(at: 1), in: cleaned) {
                let qtyStr = String(cleaned[qtyRange]).lowercased().trimmingCharacters(in: .whitespaces)
                parsedQty = parseQuantityString(qtyStr)
            }
            
            var unmatchedPrefix = ""
            if let unitRange = Range(match.range(at: 2), in: cleaned) {
                let unitCandidate = String(cleaned[unitRange]).lowercased().trimmingCharacters(in: .whitespaces)
                let resolvedUnit = resolveUnit(unitCandidate)
                if !resolvedUnit.isEmpty {
                    parsedUnit = resolvedUnit
                } else if !unitCandidate.isEmpty {
                    unmatchedPrefix = String(cleaned[unitRange]).trimmingCharacters(in: .whitespaces)
                }
            }
            
            if let nameRange = Range(match.range(at: 3), in: cleaned) {
                let candidateName = String(cleaned[nameRange]).trimmingCharacters(in: .whitespacesAndNewlines)
                let combined = [unmatchedPrefix, candidateName].filter { !$0.isEmpty }.joined(separator: " ")
                if !combined.isEmpty {
                    parsedName = combined
                }
            } else if !unmatchedPrefix.isEmpty {
                parsedName = unmatchedPrefix
            }
        }
        
        // Match food profiles for categorization, nutrition, and storage location
        return buildItemFromProfile(name: parsedName, quantity: parsedQty, userUnit: parsedUnit)
    }
    
    private static func parseQuantityString(_ str: String) -> Double {
        switch str {
        case "a", "one": return 1.0
        case "two": return 2.0
        case "three": return 3.0
        case "four": return 4.0
        case "six": return 6.0
        case "half": return 0.5
        case "dozen": return 12.0
        default: return Double(str) ?? 1.0
        }
    }
    
    private static func resolveUnit(_ candidate: String) -> String {
        var clean = candidate.trimmingCharacters(in: .whitespaces).lowercased()
        if clean.hasSuffix(" of") {
            clean = String(clean.dropLast(3)).trimmingCharacters(in: .whitespaces)
        }
        switch clean {
        case "kg", "kgs", "kilo", "kilos", "kilogram", "kilograms": return "kg"
        case "g", "gm", "gms", "gram", "grams": return "g"
        case "l", "ltr", "liter", "liters", "litre", "litres": return "L"
        case "ml", "mls", "milliliter", "milliliters": return "ml"
        case "egg", "eggs": return "eggs"
        case "piece", "pieces", "pc", "pcs": return "pcs"
        case "scoop", "scoops": return "scoops"
        case "carton", "cartons": return "cartons"
        case "bottle", "bottles": return "bottles"
        case "can", "cans": return "cans"
        case "packet", "packets", "pack", "packs": return "packs"
        case "loaf", "loaves": return "loaves"
        case "slice", "slices": return "slices"
        case "box", "boxes": return "boxes"
        case "tub", "tubs": return "tubs"
        case "jar", "jars": return "jars"
        case "bag", "bags": return "bags"
        case "bunch", "bunches": return "bunches"
        case "bar", "bars": return "bars"
        case "serving", "servings": return "servings"
        default: return ""
        }
    }
    
    private static func smartRestockThreshold(forUnit unit: String, quantity: Double, defaultCount: Double = 2.0) -> Double {
        let u = SupplyItem.normalizedUnit(unit)
        switch u {
        case "kg", "L":
            return min(max(0.1, (quantity * 0.25 * 100).rounded() / 100), 0.5)
        case "g":
            return min(max(25.0, (quantity * 0.25).rounded()), 200.0)
        case "ml":
            return min(max(25.0, (quantity * 0.25).rounded()), 150.0)
        case "eggs", "pcs":
            return min(max(1.0, (quantity * 0.25).rounded()), max(2.0, defaultCount))
        case "scoops", "servings":
            return min(max(1.0, (quantity * 0.2).rounded()), 5.0)
        default: // tubs, cartons, loaves, packs, bottles, boxes, etc.
            return quantity <= 1.0 ? 0.25 : max(0.5, (quantity * 0.25 * 10).rounded() / 10)
        }
    }
    
    private static func buildItemFromProfile(name: String, quantity: Double, userUnit: String) -> ParsedPantryItem {
        let lower = name.lowercased()
        
        // 1. Meat & Eggs
        if lower.contains("chicken") {
            let unit = userUnit == "servings" ? "kg" : userUnit
            return ParsedPantryItem(
                name: "Chicken Breast",
                quantity: quantity,
                unit: unit,
                category: .meatAndEggs,
                storageLocation: .fridge,
                proteinPerServing: 46.0,
                carbsPerServing: 0.0,
                fatPerServing: 5.0,
                caloriesPerServing: 230,
                restockThreshold: smartRestockThreshold(forUnit: unit, quantity: quantity)
            )
        } else if lower.contains("egg") {
            let unit = userUnit == "servings" ? "eggs" : userUnit
            let qty = (userUnit == "servings" && quantity == 1) ? 6 : quantity
            return ParsedPantryItem(
                name: "Whole Eggs",
                quantity: qty,
                unit: unit,
                category: .meatAndEggs,
                storageLocation: .fridge,
                proteinPerServing: 6.3,
                carbsPerServing: 0.4,
                fatPerServing: 5.0,
                caloriesPerServing: 72,
                restockThreshold: smartRestockThreshold(forUnit: unit, quantity: qty, defaultCount: 4.0)
            )
        } else if lower.contains("paneer") {
            let unit = userUnit == "servings" ? "g" : userUnit
            let qty = userUnit == "servings" ? quantity * 250.0 : quantity
            return ParsedPantryItem(
                name: "Fresh Paneer",
                quantity: qty,
                unit: unit,
                category: .meatAndEggs,
                storageLocation: .fridge,
                proteinPerServing: 18.0,
                carbsPerServing: 3.5,
                fatPerServing: 14.0,
                caloriesPerServing: 215,
                restockThreshold: smartRestockThreshold(forUnit: unit, quantity: qty)
            )
        } else if lower.contains("salmon") || lower.contains("fish") || lower.contains("tuna") {
            let unit = userUnit == "servings" ? "g" : userUnit
            let fishName = lower.contains("salmon") ? "Atlantic Salmon" : (lower.contains("tuna") ? "Tuna" : "Fresh Fish")
            let qty = userUnit == "servings" ? quantity * 250.0 : quantity
            return ParsedPantryItem(
                name: fishName,
                quantity: qty,
                unit: unit,
                category: .meatAndEggs,
                storageLocation: .freezer,
                proteinPerServing: 34.0,
                carbsPerServing: 0.0,
                fatPerServing: 12.0,
                caloriesPerServing: 245,
                restockThreshold: smartRestockThreshold(forUnit: unit, quantity: qty)
            )
        } else if lower.contains("beef") || lower.contains("steak") || lower.contains("turkey") {
            let meatName = lower.contains("steak") ? "Sirloin Steak" : (lower.contains("turkey") ? "Turkey Breast" : "Lean Beef")
            let unit = userUnit == "servings" ? "kg" : userUnit
            return ParsedPantryItem(
                name: meatName,
                quantity: quantity,
                unit: unit,
                category: .meatAndEggs,
                storageLocation: .freezer,
                proteinPerServing: 38.0,
                carbsPerServing: 0.0,
                fatPerServing: 10.0,
                caloriesPerServing: 240,
                restockThreshold: smartRestockThreshold(forUnit: unit, quantity: quantity)
            )
        }
        
        // 2. Dairy
        if lower.contains("milk") {
            let unit = userUnit == "servings" ? "L" : userUnit
            return ParsedPantryItem(
                name: "Whole Milk",
                quantity: quantity,
                unit: unit,
                category: .dairy,
                storageLocation: .fridge,
                proteinPerServing: 8.0,
                carbsPerServing: 12.0,
                fatPerServing: 8.0,
                caloriesPerServing: 150,
                restockThreshold: smartRestockThreshold(forUnit: unit, quantity: quantity)
            )
        } else if lower.contains("yogurt") || lower.contains("curd") {
            let isGreek = lower.contains("greek")
            let unit = userUnit == "servings" ? "g" : userUnit
            let qty = userUnit == "servings" ? quantity * 500.0 : quantity
            return ParsedPantryItem(
                name: isGreek ? "Greek Yogurt (0% Fat)" : "Fresh Yogurt / Curd",
                quantity: qty,
                unit: unit,
                category: .dairy,
                storageLocation: .fridge,
                proteinPerServing: isGreek ? 17.0 : 6.0,
                carbsPerServing: isGreek ? 6.0 : 8.0,
                fatPerServing: isGreek ? 0.5 : 4.0,
                caloriesPerServing: isGreek ? 100 : 90,
                restockThreshold: smartRestockThreshold(forUnit: unit, quantity: qty)
            )
        } else if lower.contains("cheese") || lower.contains("butter") {
            let unit = userUnit == "servings" ? "g" : userUnit
            let qty = userUnit == "servings" ? quantity * 200.0 : quantity
            return ParsedPantryItem(
                name: lower.contains("butter") ? "Butter" : "Cheddar Cheese",
                quantity: qty,
                unit: unit,
                category: .dairy,
                storageLocation: .fridge,
                proteinPerServing: 7.0,
                carbsPerServing: 0.5,
                fatPerServing: 9.0,
                caloriesPerServing: 110,
                restockThreshold: smartRestockThreshold(forUnit: unit, quantity: qty)
            )
        }
        
        // 3. Grains & Flour
        if lower.contains("rice") {
            let unit = userUnit == "servings" ? "kg" : userUnit
            return ParsedPantryItem(
                name: lower.contains("brown") ? "Brown Rice" : "White Rice",
                quantity: quantity,
                unit: unit,
                category: .grainsAndFlour,
                storageLocation: .cupboard,
                proteinPerServing: 4.2,
                carbsPerServing: 45.0,
                fatPerServing: 0.5,
                caloriesPerServing: 205,
                restockThreshold: smartRestockThreshold(forUnit: unit, quantity: quantity)
            )
        } else if lower.contains("oat") || lower.contains("oats") {
            let unit = userUnit == "servings" ? "g" : userUnit
            let qty = userUnit == "servings" ? quantity * 500.0 : quantity
            return ParsedPantryItem(
                name: "Rolled Oats",
                quantity: qty,
                unit: unit,
                category: .grainsAndFlour,
                storageLocation: .cupboard,
                proteinPerServing: 5.0,
                carbsPerServing: 27.0,
                fatPerServing: 2.5,
                caloriesPerServing: 150,
                restockThreshold: smartRestockThreshold(forUnit: unit, quantity: qty)
            )
        } else if lower.contains("bread") || lower.contains("roti") || lower.contains("chapati") {
            let breadName = lower.contains("roti") ? "Wheat Roti" : "Whole Wheat Bread"
            let unit = userUnit == "servings" ? "loaves" : userUnit
            return ParsedPantryItem(
                name: breadName,
                quantity: quantity,
                unit: unit,
                category: .grainsAndFlour,
                storageLocation: .cupboard,
                proteinPerServing: 8.0,
                carbsPerServing: 26.0,
                fatPerServing: 2.0,
                caloriesPerServing: 160,
                restockThreshold: smartRestockThreshold(forUnit: unit, quantity: quantity)
            )
        } else if lower.contains("atta") || lower.contains("flour") || lower.contains("pasta") || lower.contains("quinoa") {
            let grainName = lower.contains("pasta") ? "Pasta" : (lower.contains("atta") ? "Whole Wheat Atta" : "Flour")
            let unit = userUnit == "servings" ? "kg" : userUnit
            return ParsedPantryItem(
                name: grainName,
                quantity: quantity,
                unit: unit,
                category: .grainsAndFlour,
                storageLocation: .cupboard,
                proteinPerServing: 7.0,
                carbsPerServing: 42.0,
                fatPerServing: 1.0,
                caloriesPerServing: 200,
                restockThreshold: smartRestockThreshold(forUnit: unit, quantity: quantity)
            )
        }
        
        // 4. Vegetables
        if lower.contains("spinach") || lower.contains("palak") || lower.contains("broccoli") || lower.contains("onion") || lower.contains("tomato") || lower.contains("vegetable") || lower.contains("veggie") || lower.contains("carrot") || lower.contains("cucumber") {
            let vegName = lower.contains("spinach") ? "Fresh Spinach" : (lower.contains("broccoli") ? "Broccoli" : (lower.contains("tomato") ? "Tomatoes" : "Fresh Vegetables"))
            let unit = userUnit == "servings" ? "g" : userUnit
            let qty = userUnit == "servings" ? quantity * 250.0 : quantity
            return ParsedPantryItem(
                name: vegName,
                quantity: qty,
                unit: unit,
                category: .vegetables,
                storageLocation: .fridge,
                proteinPerServing: 2.5,
                carbsPerServing: 4.0,
                fatPerServing: 0.3,
                caloriesPerServing: 30,
                restockThreshold: smartRestockThreshold(forUnit: unit, quantity: qty)
            )
        }
        
        // 5. Fruit
        if lower.contains("banana") || lower.contains("apple") || lower.contains("orange") || lower.contains("berry") || lower.contains("berries") || lower.contains("fruit") {
            let fruitName = lower.contains("banana") ? "Bananas" : (lower.contains("apple") ? "Apples" : "Fresh Fruit")
            let unit = userUnit == "servings" ? "pcs" : userUnit
            let qty = (userUnit == "servings" && quantity == 1) ? 6 : quantity
            return ParsedPantryItem(
                name: fruitName,
                quantity: qty,
                unit: unit,
                category: .fruit,
                storageLocation: lower.contains("banana") ? .cupboard : .fridge,
                proteinPerServing: 1.1,
                carbsPerServing: 25.0,
                fatPerServing: 0.3,
                caloriesPerServing: 105,
                restockThreshold: smartRestockThreshold(forUnit: unit, quantity: qty, defaultCount: 2.0)
            )
        }
        
        // 6. Oils & Spices
        if lower.contains("oil") || lower.contains("ghee") || lower.contains("spice") || lower.contains("salt") || lower.contains("sauce") {
            let oilName = lower.contains("olive") ? "Extra Virgin Olive Oil" : (lower.contains("ghee") ? "Pure Desi Ghee" : "Cooking Oil")
            let unit = userUnit == "servings" ? "ml" : userUnit
            let qty = userUnit == "servings" ? quantity * 500.0 : quantity
            return ParsedPantryItem(
                name: oilName,
                quantity: qty,
                unit: unit,
                category: .oilsAndSpices,
                storageLocation: .cupboard,
                proteinPerServing: 0.0,
                carbsPerServing: 0.0,
                fatPerServing: 14.0,
                caloriesPerServing: 120,
                restockThreshold: smartRestockThreshold(forUnit: unit, quantity: qty)
            )
        }
        
        // 7. Snacks & Nuts
        if lower.contains("nut") || lower.contains("peanut") || lower.contains("almond") || lower.contains("snack") || lower.contains("bar") {
            let snackName = lower.contains("peanut butter") ? "Peanut Butter" : (lower.contains("bar") ? "Protein Bar" : "Mixed Nuts")
            let unit = userUnit == "servings" ? (lower.contains("bar") ? "bars" : "g") : userUnit
            let qty = (userUnit == "servings" && !lower.contains("bar")) ? quantity * 250.0 : quantity
            return ParsedPantryItem(
                name: snackName,
                quantity: qty,
                unit: unit,
                category: .snacks,
                storageLocation: .cupboard,
                proteinPerServing: 8.0,
                carbsPerServing: 6.0,
                fatPerServing: 15.0,
                caloriesPerServing: 180,
                restockThreshold: smartRestockThreshold(forUnit: unit, quantity: qty)
            )
        }
        
        // 8. Drinks
        if lower.contains("water") || lower.contains("juice") || lower.contains("drink") || lower.contains("coffee") {
            let unit = userUnit == "servings" ? "L" : userUnit
            return ParsedPantryItem(
                name: lower.capitalized,
                quantity: quantity,
                unit: unit,
                category: .drinks,
                storageLocation: .fridge,
                proteinPerServing: 0,
                carbsPerServing: 0,
                fatPerServing: 0,
                caloriesPerServing: 0,
                restockThreshold: smartRestockThreshold(forUnit: unit, quantity: quantity)
            )
        }
        
        // 9. Supplements
        if lower.contains("protein") || lower.contains("whey") || lower.contains("creatine") || lower.contains("bcaa") || lower.contains("vitamin") {
            let suppName = lower.contains("creatine") ? "Creatine Monohydrate" : "Whey Protein Isolate"
            let isCreatine = lower.contains("creatine")
            let unit = userUnit == "servings" ? (isCreatine ? "servings" : "scoops") : userUnit
            let qty = (userUnit == "servings" && quantity == 1) ? (isCreatine ? 60 : 30) : quantity
            return ParsedPantryItem(
                name: suppName,
                quantity: qty,
                unit: unit,
                category: .supplement,
                storageLocation: .cupboard,
                proteinPerServing: isCreatine ? 0.0 : 25.0,
                carbsPerServing: isCreatine ? 0.0 : 1.5,
                fatPerServing: isCreatine ? 0.0 : 1.0,
                caloriesPerServing: isCreatine ? 0 : 120,
                restockThreshold: smartRestockThreshold(forUnit: unit, quantity: qty)
            )
        }
        
        // Fallback for general custom items
        let capitalized = name.trimmingCharacters(in: .whitespaces).capitalized
        return ParsedPantryItem(
            name: capitalized.isEmpty ? "Pantry Item" : capitalized,
            quantity: quantity,
            unit: userUnit,
            category: .grainsAndFlour,
            storageLocation: .cupboard,
            proteinPerServing: 0,
            carbsPerServing: 0,
            fatPerServing: 0,
            caloriesPerServing: 0,
            restockThreshold: smartRestockThreshold(forUnit: userUnit, quantity: quantity),
            notes: "Custom Pantry Item"
        )
    }
}
