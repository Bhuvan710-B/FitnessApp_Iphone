import SwiftUI
import SwiftData

public struct WhatShouldIEatNowCard: View {
    @Environment(\.modelContext) private var modelContext
    public let remainingCalories: Int
    public let remainingProtein: Double
    public let availablePantry: [SupplyItem]
    
    @AppStorage("emberPersonalityTone") private var storedToneString: String = "Encouraging"
    @AppStorage("companionName") private var companionName: String = "Ember"
    
    public init(remainingCalories: Int, remainingProtein: Double, availablePantry: [SupplyItem]) {
        self.remainingCalories = remainingCalories
        self.remainingProtein = remainingProtein
        self.availablePantry = availablePantry
    }
    
    private var tone: PersonalityTone {
        PersonalityTone(rawValue: storedToneString) ?? .encouraging
    }
    
    private struct Recommendation {
        let title: String
        let description: String
        let calories: Int
        let protein: Double
        let itemsToDeduct: [SupplyItem]
    }
    
    private var recommendation: Recommendation {
        if remainingCalories <= 50 && remainingProtein <= 5.0 {
            return Recommendation(
                title: "Daily Nutrition Goal Hit! 🌟",
                description: "\(companionName) is fully energized! Focus on rest and hydration now.",
                calories: 0,
                protein: 0,
                itemsToDeduct: []
            )
        }
        
        let hasEggs = availablePantry.first { $0.name.localizedCaseInsensitiveContains("Egg") && $0.currentQuantity >= 2 }
        let hasWhey = availablePantry.first {
            ($0.name.localizedCaseInsensitiveContains("Whey") || $0.name.localizedCaseInsensitiveContains("Protein")) &&
            ((SupplyItem.normalizedUnit($0.unit) == "kg" && $0.currentQuantity >= 0.03) ||
             (SupplyItem.normalizedUnit($0.unit) == "g" && $0.currentQuantity >= 30) ||
             (SupplyItem.normalizedUnit($0.unit) != "kg" && SupplyItem.normalizedUnit($0.unit) != "g" && $0.currentQuantity >= 1))
        }
        let hasYogurt = availablePantry.first { $0.name.localizedCaseInsensitiveContains("Yogurt") && ((SupplyItem.normalizedUnit($0.unit) == "kg" && $0.currentQuantity >= 0.1) || (SupplyItem.normalizedUnit($0.unit) == "g" && $0.currentQuantity >= 100) || (SupplyItem.normalizedUnit($0.unit) != "kg" && SupplyItem.normalizedUnit($0.unit) != "g" && $0.currentQuantity >= 1)) }
        let hasChicken = availablePantry.first { $0.name.localizedCaseInsensitiveContains("Chicken") && ((SupplyItem.normalizedUnit($0.unit) == "g" && $0.currentQuantity >= 150) || (SupplyItem.normalizedUnit($0.unit) != "g" && $0.currentQuantity >= 0.15)) }
        let hasRice = availablePantry.first { $0.name.localizedCaseInsensitiveContains("Rice") && ((SupplyItem.normalizedUnit($0.unit) == "kg" && $0.currentQuantity >= 0.15) || (SupplyItem.normalizedUnit($0.unit) == "g" && $0.currentQuantity >= 100) || (SupplyItem.normalizedUnit($0.unit) != "kg" && SupplyItem.normalizedUnit($0.unit) != "g" && $0.currentQuantity >= 1)) }
        let hasOats = availablePantry.first { $0.name.localizedCaseInsensitiveContains("Oat") && ((SupplyItem.normalizedUnit($0.unit) == "kg" && $0.currentQuantity >= 0.05) || (SupplyItem.normalizedUnit($0.unit) == "g" && $0.currentQuantity >= 50) || (SupplyItem.normalizedUnit($0.unit) != "kg" && SupplyItem.normalizedUnit($0.unit) != "g" && $0.currentQuantity >= 1)) }
        
        if remainingProtein >= 25 {
            if let c = hasChicken, let r = hasRice {
                return Recommendation(
                    title: "Chicken & Rice Plate",
                    description: "You need \(Int(remainingProtein))g protein. 150g Chicken + 1 cup Rice from your fridge & cupboard delivers 48g protein and 420 kcal.",
                    calories: 420,
                    protein: 48.0,
                    itemsToDeduct: [c, r]
                )
            } else if let w = hasWhey, let o = hasOats {
                return Recommendation(
                    title: "High-Protein Oatmeal",
                    description: "Fast recovery: 1 scoop Whey + 50g Oats gives you 32g protein and 310 kcal to close your target.",
                    calories: 310,
                    protein: 32.0,
                    itemsToDeduct: [w, o]
                )
            } else if let e = hasEggs {
                return Recommendation(
                    title: "3 Boiled Eggs & Toast",
                    description: "High biological value protein: 3 eggs from the fridge gives 19g clean protein and 215 kcal.",
                    calories: 215,
                    protein: 19.0,
                    itemsToDeduct: [e]
                )
            } else if let y = hasYogurt {
                return Recommendation(
                    title: "Greek Yogurt Bowl",
                    description: "Quick snack: 200g Greek Yogurt from the fridge provides 20g casein protein and 140 kcal.",
                    calories: 140,
                    protein: 20.0,
                    itemsToDeduct: [y]
                )
            }
        }
        
        // Moderate protein or snack recommendation
        if let y = hasYogurt {
            return Recommendation(
                title: "Greek Yogurt Snack",
                description: "Light snack: 150g Greek Yogurt delivers 15g protein and 110 kcal.",
                calories: 110,
                protein: 15.0,
                itemsToDeduct: [y]
            )
        } else if let w = hasWhey {
            return Recommendation(
                title: "Whey Protein Shake",
                description: "Clean recovery: 1 scoop with water provides 25g pure protein and only 120 kcal.",
                calories: 120,
                protein: 25.0,
                itemsToDeduct: [w]
            )
        }
        
        return Recommendation(
            title: "Balanced Fuel Snack",
            description: "You have \(Int(remainingProtein))g protein and \(remainingCalories) kcal remaining. Check your Pantry to log a snack.",
            calories: min(remainingCalories, 250),
            protein: min(remainingProtein, 20.0),
            itemsToDeduct: []
        )
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 5) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 11, weight: .black))
                        .foregroundStyle(Color(hex: "#73F233"))
                    Text("WHAT SHOULD I EAT NOW?")
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .tracking(1.2)
                        .foregroundStyle(Color(hex: "#73F233"))
                }
                
                Spacer()
                
                Text("\(remainingCalories) kcal • \(Int(remainingProtein))g P left")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.white.opacity(0.6))
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(recommendation.title)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                
                Text(recommendation.description)
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.8))
                    .lineSpacing(2)
            }
            
            if recommendation.calories > 0 {
                HStack {
                    Spacer()
                    Button {
                        logRecommendation(recommendation)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 12, weight: .bold))
                            Text("Cook & Log (+\(Int(recommendation.protein))g P)")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(.black)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 7)
                        .background(Color(hex: "#73F233"), in: Capsule())
                    }
                }
                .padding(.top, 2)
            }
        }
        .padding(14)
        .background(Color(hex: "#73F233").opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color(hex: "#73F233").opacity(0.3), lineWidth: 1))
    }
    
    private func logRecommendation(_ rec: Recommendation) {
        let fatG = rec.calories > 0 ? min(15.0, max(2.0, Double(rec.calories) * 0.015)) : 0.0
        let remainingKcalForCarbs = max(0.0, Double(rec.calories) - (rec.protein * 4.0) - (fatG * 9.0))
        let carbsG = (remainingKcalForCarbs / 4.0).rounded()
        
        let entry = FoodLog(
            name: rec.title,
            mealType: .lunch,
            calories: rec.calories,
            proteinGrams: rec.protein,
            carbsGrams: carbsG,
            fatGrams: fatG,
            timestamp: Date()
        )
        modelContext.insert(entry)
        
        for item in rec.itemsToDeduct {
            let normUnit = SupplyItem.normalizedUnit(item.unit)
            if item.name.localizedCaseInsensitiveContains("Egg") && (normUnit == "eggs" || normUnit == "pcs") {
                item.consume(amount: rec.title.contains("3 ") ? 3 : 2)
            } else {
                item.consume(amount: SupplyItem.defaultServingDeduction(for: item))
            }
        }
        guard modelContext.safeSave(actionDescription: "logging recommended meal") else { return }
        
        let reaction = EmberReactionService.shared.reactToMeal(
            name: rec.title,
            protein: rec.protein,
            calories: rec.calories,
            tone: tone
        )
        AppFeedbackService.shared.showSuccess(reaction)
        HapticFeedbackManager.shared.success()
    }
}
