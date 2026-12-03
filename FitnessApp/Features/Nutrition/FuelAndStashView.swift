import SwiftUI
import SwiftData

public struct FuelAndStashView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FoodLog.timestamp, order: .reverse) private var foodLogs: [FoodLog]
    @Query(sort: \SupplyItem.name) private var supplies: [SupplyItem]
    @Query(sort: \WorkoutSession.date, order: .reverse) private var recentWorkouts: [WorkoutSession]
    @Query private var userProfiles: [UserProfile]
    
    @State private var selectedTab: Int = 0 // 0 = Meals & Fuel, 1 = Pantry & Stash
    @State private var showingAddSupplySheet: Bool = false
    @State private var showingAddMealSheet: Bool = false
    @State private var showingShoppingList: Bool = false
    @State private var selectedMealForEdit: FoodLog? = nil
    @State private var selectedPortion: Double = 1.0 // 0.75, 1.0, 1.35
    @State private var selectedStorageFilter: String = "All"
    @State private var pantrySearchQuery: String = ""
    @AppStorage("emberPersonalityTone") private var emberPersonalityTone: String = "Encouraging"
    
    private var userProfile: UserProfile {
        userProfiles.first ?? UserProfile()
    }
    
    private var todayLogs: [FoodLog] {
        let calendar = Calendar.current
        return foodLogs.filter { calendar.isDateInToday($0.timestamp) }
    }
    
    private var totalCalories: Int {
        todayLogs.reduce(0) { $0 + $1.calories }
    }
    
    private var totalProtein: Double {
        todayLogs.reduce(0.0) { $0 + $1.proteinGrams }
    }
    
    private var totalCarbs: Double {
        todayLogs.reduce(0.0) { $0 + $1.carbsGrams }
    }
    
    private var totalFat: Double {
        todayLogs.reduce(0.0) { $0 + $1.fatGrams }
    }
    
    private var distinctRecentFoodLogs: [FoodLog] {
        var seen = Set<String>()
        var unique: [FoodLog] = []
        for log in foodLogs {
            let key = log.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            if !seen.contains(key) && !key.isEmpty {
                seen.insert(key)
                unique.append(log)
            }
            if unique.count >= 6 { break }
        }
        return unique
    }
    
    public init() {}
    
    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    // Segmented Mode Switcher
                    tabSwitcher
                    
                    if selectedTab == 0 {
                        mealsAndFuelSection
                    } else {
                        suppliesAndGearSection
                    }
                }
                .padding(.horizontal, Spacing.md)
                .padding(.top, Spacing.xs)
                .padding(.bottom, 96)
            }
            .scrollDismissesKeyboard(.immediately)
            .scrollIndicators(.hidden)
            .dismissKeyboardOnTap()
            .navigationTitle("Fuel & Stash")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        hideKeyboard()
                    }
                    .font(.system(size: 14, weight: .bold))
                }
            }
            .sheet(isPresented: $showingAddSupplySheet) {
                AddPantryItemSheet()
            }
            .sheet(isPresented: $showingShoppingList) {
                PantryShoppingListView()
            }
            .sheet(isPresented: $showingAddMealSheet) {
                AddMealSheet()
            }
            .sheet(item: $selectedMealForEdit) { meal in
                EditMealSheet(meal: meal)
            }
            .onAppear {
                let args = ProcessInfo.processInfo.arguments
                if args.contains("-segmentSupplies") || args.contains("-openPantry") {
                    selectedTab = 1
                }
                if args.contains("-seedPantryDemo") || supplies.isEmpty {
                    seedPantryDemoDataIfNeeded()
                }
                if args.contains("-testShoppingList") {
                    selectedTab = 1
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        showingShoppingList = true
                    }
                }
                if args.contains("-testAddPantry") {
                    selectedTab = 1
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        showingAddSupplySheet = true
                    }
                }
                if args.contains("-testAddMealSheet") {
                    showingAddMealSheet = true
                }
                if args.contains("-testEditMeal") {
                    if foodLogs.isEmpty {
                        let sample = FoodLog(name: "Grilled Chicken & Rice Bowl", mealType: .lunch, calories: 520, proteinGrams: 48, carbsGrams: 62, fatGrams: 8, timestamp: Date())
                        modelContext.insert(sample)
                        _ = modelContext.safeSave(actionDescription: "seeding test meal")
                    }
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        if let first = foodLogs.first {
                            selectedMealForEdit = first
                        }
                    }
                }
            }
        }
    }
    
    private func seedPantryDemoDataIfNeeded() {
        guard supplies.isEmpty else { return }
        
        let chicken = SupplyItem(
            name: "Chicken Breast",
            category: .meatAndEggs,
            storageLocation: .fridge,
            currentQuantity: 1.0,
            totalCapacity: 1.0,
            unit: "kg",
            restockThreshold: 0.3,
            expiryDate: Calendar.current.date(byAdding: .day, value: 5, to: Date()),
            caloriesPerServing: 230,
            proteinPerServing: 46.0,
            carbsPerServing: 0.0,
            fatPerServing: 5.0
        )
        
        let eggs = SupplyItem(
            name: "Whole Eggs",
            category: .meatAndEggs,
            storageLocation: .fridge,
            currentQuantity: 12,
            totalCapacity: 12,
            unit: "eggs",
            restockThreshold: 4,
            expiryDate: Calendar.current.date(byAdding: .day, value: 14, to: Date()),
            caloriesPerServing: 72,
            proteinPerServing: 6.3,
            carbsPerServing: 0.4,
            fatPerServing: 5.0
        )
        
        let rice = SupplyItem(
            name: "White Rice",
            category: .grainsAndFlour,
            storageLocation: .cupboard,
            currentQuantity: 2.0,
            totalCapacity: 2.0,
            unit: "kg",
            restockThreshold: 0.5,
            caloriesPerServing: 205,
            proteinPerServing: 4.2,
            carbsPerServing: 45.0,
            fatPerServing: 0.5
        )
        
        let spinach = SupplyItem(
            name: "Fresh Spinach",
            category: .vegetables,
            storageLocation: .fridge,
            currentQuantity: 50, // Low stock!
            totalCapacity: 250,
            unit: "g",
            restockThreshold: 100,
            expiryDate: Calendar.current.date(byAdding: .day, value: 2, to: Date()), // About to expire!
            caloriesPerServing: 25,
            proteinPerServing: 2.5,
            carbsPerServing: 4.0,
            fatPerServing: 0.3
        )
        
        let milk = SupplyItem(
            name: "Whole Milk",
            category: .dairy,
            storageLocation: .fridge,
            currentQuantity: 1.0,
            totalCapacity: 1.0,
            unit: "L",
            restockThreshold: 0.3,
            expiryDate: Calendar.current.date(byAdding: .day, value: 2, to: Date()), // About to expire!
            caloriesPerServing: 150,
            proteinPerServing: 8.0,
            carbsPerServing: 12.0,
            fatPerServing: 8.0
        )
        
        let whey = SupplyItem(
            name: "Whey Protein Isolate",
            category: .supplement,
            storageLocation: .cupboard,
            currentQuantity: 30,
            totalCapacity: 30,
            unit: "scoops",
            restockThreshold: 5,
            caloriesPerServing: 120,
            proteinPerServing: 27.0,
            carbsPerServing: 1.0,
            fatPerServing: 0.5
        )
        
        let salmon = SupplyItem(
            name: "Atlantic Salmon",
            category: .meatAndEggs,
            storageLocation: .freezer,
            currentQuantity: 500,
            totalCapacity: 500,
            unit: "g",
            restockThreshold: 200,
            expiryDate: Calendar.current.date(byAdding: .day, value: 30, to: Date()),
            caloriesPerServing: 245,
            proteinPerServing: 34.0,
            carbsPerServing: 0.0,
            fatPerServing: 12.0
        )
        
        modelContext.insert(chicken)
        modelContext.insert(eggs)
        modelContext.insert(rice)
        modelContext.insert(spinach)
        modelContext.insert(milk)
        modelContext.insert(whey)
        modelContext.insert(salmon)
        _ = modelContext.safeSave(actionDescription: "seeding demo pantry")
    }
    
    // MARK: - Segmented Switcher
    private var tabSwitcher: some View {
        HStack(spacing: 6) {
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                    selectedTab = 0
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "fork.knife")
                    Text("Meals & Nutrition")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                }
                .foregroundStyle(selectedTab == 0 ? .black : .white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(
                    Capsule().fill(selectedTab == 0 ? SectionTheme.nutrition.accentColor : Color.white.opacity(0.06))
                )
            }
            
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                    selectedTab = 1
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "cabinet.fill")
                    Text("Pantry & Stash")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                }
                .foregroundStyle(selectedTab == 1 ? .black : .white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(
                    Capsule().fill(selectedTab == 1 ? SectionTheme.nutrition.accentColor : Color.white.opacity(0.06))
                )
            }
        }
        .padding(4)
        .background(Capsule().fill(Color.white.opacity(0.05)))
    }
    
    // MARK: - 1. Meals & Fuel Section (Intuitive Estimator)
    private var mealsAndFuelSection: some View {
        VStack(spacing: Spacing.lg) {
            // Meals Header & Add Button
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("DAILY NUTRITION")
                        .font(FitnessTheme.Typography.caption)
                        .foregroundStyle(SectionTheme.nutrition.accentColor)
                    Text("\(todayLogs.count) Meals Logged")
                        .font(FitnessTheme.Typography.title3)
                        .foregroundStyle(.white)
                }
                Spacer()
                Button {
                    showingAddMealSheet = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "plus")
                        Text("Log Meal")
                    }
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(SectionTheme.nutrition.accentColor)
                    .clipShape(Capsule())
                }
            }
            
            // Visual Ceramic Plate
            PlateIllustrationView(
                proteinGrams: totalProtein,
                carbsGrams: totalCarbs,
                fatGrams: totalFat,
                targetCalories: userProfile.dailyCalorieTarget,
                currentCalories: totalCalories
            )
            .frame(height: 180)
            
            // Macro Totals Card
            HStack(spacing: 12) {
                macroStat(label: "Calories", val: "\(totalCalories)", unit: "/ \(userProfile.dailyCalorieTarget) kcal", color: .white)
                macroStat(label: "Protein", val: "\(Int(totalProtein))g", unit: "/ \(Int(userProfile.dailyProteinTargetGrams))g", color: SectionTheme.workouts.accentColor)
                macroStat(label: "Carbs", val: "\(Int(totalCarbs))g", unit: "/ \(Int(userProfile.dailyCarbsTargetGrams))g", color: SectionTheme.muscles.accentColor)
                macroStat(label: "Fats", val: "\(Int(totalFat))g", unit: "/ \(Int(userProfile.dailyFatTargetGrams))g", color: SectionTheme.today.accentColor)
            }
            .padding(Spacing.md)
            .layeredGlass(accent: SectionTheme.nutrition.accentColor, cornerRadius: CornerRadius.md)
            
            // What Should I Eat Now? (Part 3)
            let remainingCal = max(0, userProfile.dailyCalorieTarget - totalCalories)
            let remainingProtein = max(0.0, userProfile.dailyProteinTargetGrams - totalProtein)
            WhatShouldIEatNowCard(
                remainingCalories: remainingCal,
                remainingProtein: remainingProtein,
                availablePantry: supplies.filter { $0.currentQuantity > 0 }
            )
            
            // Frequent & Recent Logged Meals (1-Tap Re-log)
            VStack(alignment: .leading, spacing: Spacing.sm) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("FREQUENT & RECENT MEALS")
                            .font(FitnessTheme.Typography.caption)
                            .foregroundStyle(SectionTheme.nutrition.accentColor)
                            .tracking(1.2)
                        Text("1-tap to re-log your regular meals without recalculating")
                            .font(.system(size: 11, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.6))
                    }
                    Spacer()
                }
                
                // Stash-Powered Recommendations (Real-time synced with Supplies Inventory)
                let realFoodSupplies = supplies.filter { ($0.category == .supplement || $0.category == .hydrationAid) && $0.currentQuantity > 0 }
                if !realFoodSupplies.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 4) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(SectionTheme.nutrition.accentColor)
                            Text("FROM YOUR ACTIVE STASH INVENTORY")
                                .font(.system(size: 10, weight: .black, design: .rounded))
                                .foregroundStyle(SectionTheme.nutrition.accentColor)
                                .tracking(1.2)
                        }
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: Spacing.sm) {
                                ForEach(realFoodSupplies) { item in
                                    let hasCustomMacros = item.caloriesPerServing > 0 || item.proteinPerServing > 0
                                    let isProtein = item.name.localizedCaseInsensitiveContains("Protein") || item.name.localizedCaseInsensitiveContains("Whey")
                                    let isCreatine = item.name.localizedCaseInsensitiveContains("Creatine")
                                    let isOats = item.name.localizedCaseInsensitiveContains("Oat")
                                    
                                    let cal = hasCustomMacros ? item.caloriesPerServing : (isProtein ? 130 : (isCreatine ? 0 : (isOats ? 320 : 50)))
                                    let p = hasCustomMacros ? item.proteinPerServing : (isProtein ? 25.0 : (isCreatine ? 0.0 : (isOats ? 12.0 : 2.0)))
                                    let c = hasCustomMacros ? item.carbsPerServing : (isProtein ? 2.0 : (isCreatine ? 0.0 : (isOats ? 54.0 : 8.0)))
                                    let f = hasCustomMacros ? item.fatPerServing : (isProtein ? 1.5 : (isCreatine ? 0.0 : (isOats ? 5.0 : 0.0)))
                                    
                                    stashMealChip(
                                        title: isProtein ? "1 Scoop \(item.name)" : (isCreatine ? "Daily Creatine Serving" : (isOats ? "Bowl of \(item.name)" : "\(item.name) Serving")),
                                        supplyName: item.name,
                                        servingsLeftText: "\(formatQty(item.currentQuantity)) \(item.unit)",
                                        calories: cal,
                                        protein: p,
                                        carbs: c,
                                        fat: f,
                                        icon: isProtein ? "drop.fill" : (isCreatine ? "flame.fill" : (isOats ? "leaf.fill" : item.category.icon)),
                                        color: isProtein ? .cyan : (isCreatine ? .orange : (isOats ? .green : SectionTheme.nutrition.accentColor))
                                    )
                                }
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
                
                // Frequent & Recent Athlete Meals Grid (Driven by user's actual history)
                let recentDistinct = distinctRecentFoodLogs
                if !recentDistinct.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("YOUR RECENT MEALS (1-TAP RE-LOG)")
                            .font(.system(size: 10, weight: .black, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.6))
                            .tracking(1.0)
                        
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Spacing.sm) {
                            ForEach(recentDistinct) { entry in
                                recentOrFrequentMealItem(
                                    name: entry.name,
                                    cal: entry.calories,
                                    p: Int(entry.proteinGrams),
                                    c: Int(entry.carbsGrams),
                                    f: Int(entry.fatGrams),
                                    icon: "repeat"
                                )
                            }
                        }
                    }
                } else if realFoodSupplies.isEmpty {
                    VStack(spacing: 6) {
                        Text("No recent meals yet")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.8))
                        Text("Tap '+ Log Meal' to build meals with automatic macro calculation.")
                            .font(.system(size: 11, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.5))
                            .multilineTextAlignment(.center)
                    }
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(Spacing.md)
            .layeredGlass(accent: SectionTheme.nutrition.accentColor, cornerRadius: CornerRadius.lg)
            
            // Today's Meal Timeline
            todayMealsList
        }
    }
    
    private func recentOrFrequentMealItem(name: String, cal: Int, p: Int, c: Int, f: Int, icon: String) -> some View {
        Button {
            logPresetMeal(name: name, calories: cal, protein: Double(p), carbs: Double(c), fat: Double(f))
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: icon)
                        .foregroundStyle(SectionTheme.nutrition.accentColor)
                    Spacer()
                    Text("+\(cal) kcal")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(SectionTheme.nutrition.accentColor)
                }
                
                Text(name)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                
                HStack {
                    Text("\(p)g P • \(c)g C • \(f)g F")
                        .font(.system(size: 10, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.6))
                    Spacer()
                    Image(systemName: "plus.circle.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(SectionTheme.nutrition.accentColor)
                }
            }
            .padding(12)
            .background(Color.white.opacity(0.05))
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(Color.white.opacity(0.08), lineWidth: 1)
            )
        }
        .sensoryFeedback(.impact, trigger: totalCalories)
    }
    
    private func stashMealChip(
        title: String,
        supplyName: String,
        servingsLeftText: String,
        calories: Int,
        protein: Double,
        carbs: Double,
        fat: Double,
        icon: String,
        color: Color
    ) -> some View {
        Button {
            logPresetMeal(
                name: title,
                calories: calories,
                protein: protein,
                carbs: carbs,
                fat: fat,
                matchedSupplyName: supplyName
            )
        } label: {
            VStack(alignment: .leading, spacing: 5) {
                HStack {
                    Image(systemName: icon)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(color)
                    Spacer()
                    Text("IN STASH")
                        .font(.system(size: 8, weight: .black, design: .rounded))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(color.opacity(0.2), in: Capsule())
                        .foregroundStyle(color)
                }
                
                Text(title)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                
                Text("Using \(supplyName) (\(servingsLeftText) left)")
                    .font(.system(size: 10, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.6))
                    .lineLimit(1)
                
                HStack {
                    Text("\(calories) kcal")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(color)
                    Spacer()
                    Text("+\(Int(protein))g P")
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                }
            }
            .padding(10)
            .frame(width: 175)
            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: CornerRadius.md))
            .overlay(RoundedRectangle(cornerRadius: CornerRadius.md).stroke(color.opacity(0.35), lineWidth: 1))
        }
    }
    
    private func formatQty(_ val: Double) -> String {
        SupplyItem.formatQuantity(val)
    }
    
    private func logPresetMeal(name: String, calories: Int, protein: Double, carbs: Double, fat: Double, matchedSupplyName: String? = nil) {
        let log = FoodLog(
            name: name,
            calories: calories,
            proteinGrams: protein,
            carbsGrams: carbs,
            fatGrams: fat
        )
        modelContext.insert(log)
        
        // Deduct 1 unit-aware serving from matched supply if present
        if let supplyName = matchedSupplyName,
           let matchedSupply = supplies.first(where: { $0.name.localizedCaseInsensitiveCompare(supplyName) == .orderedSame })
            ?? supplies.first(where: { $0.name.localizedCaseInsensitiveContains(supplyName) }) {
            let deduction = SupplyItem.defaultServingDeduction(for: matchedSupply)
            matchedSupply.consume(amount: deduction)
        }
        
        guard modelContext.safeSave(actionDescription: "logging meal") else { return }
        HapticFeedbackManager.shared.success()
        AppFeedbackService.shared.showSuccess("Logged '\(name)' (+\(calories) kcal)")
    }
    
    private func macroStat(label: String, val: String, unit: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label.uppercased())
                .font(.system(size: 9, weight: .black, design: .rounded))
                .foregroundStyle(color.opacity(0.8))
            Text(val)
                .font(.system(size: 16, weight: .black, design: .rounded))
                .foregroundStyle(.white)
            Text(unit)
                .font(.system(size: 9, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.45))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var todayMealsList: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text("Today's Meals (\(todayLogs.count))")
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            
            if todayLogs.isEmpty {
                Text("No meals logged today. Tap a quick meal preset above!")
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.45))
                    .padding(.vertical, 8)
            } else {
                ForEach(todayLogs) { entry in
                    HStack {
                        Button {
                            selectedMealForEdit = entry
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(entry.name)
                                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                                        .foregroundStyle(.white)
                                    Text("\(Int(entry.proteinGrams))g Protein • \(Int(entry.carbsGrams))g Carbs • \(Int(entry.fatGrams))g Fat")
                                        .font(.system(size: 11, design: .rounded))
                                        .foregroundStyle(Color.white.opacity(0.5))
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text("\(entry.calories) kcal")
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .foregroundStyle(SectionTheme.nutrition.accentColor)
                                }
                            }
                        }
                        .buttonStyle(.plain)
                        
                        Button {
                            let context = modelContext
                            let name = entry.name
                            let mealTypeStr = entry.mealType
                            let cal = entry.calories
                            let p = entry.proteinGrams
                            let c = entry.carbsGrams
                            let f = entry.fatGrams
                            let time = entry.timestamp
                            withAnimation(.spring(response: 0.35)) {
                                modelContext.delete(entry)
                                _ = modelContext.safeSave(actionDescription: "deleting meal")
                            }
                            AppFeedbackService.shared.showUndo("Deleted '\(name)'") {
                                let restored = FoodLog(
                                    name: name,
                                    mealType: MealType(rawValue: mealTypeStr) ?? .breakfast,
                                    calories: cal,
                                    proteinGrams: p,
                                    carbsGrams: c,
                                    fatGrams: f,
                                    timestamp: time
                                )
                                restored.mealType = mealTypeStr
                                context.insert(restored)
                                _ = context.safeSave(actionDescription: "restoring meal")
                            }
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 12))
                                .foregroundStyle(Color.white.opacity(0.4))
                                .padding(6)
                        }
                    }
                    .padding(Spacing.sm)
                    .layeredGlass(accent: SectionTheme.nutrition.accentColor, cornerRadius: CornerRadius.sm, glowIntensity: 0.1)
                }
            }
        }
    }
    
    // MARK: - 2. Pantry & Stash Section (Part 2)
    private var fridgeCount: Int { supplies.filter { $0.storageLocation == .fridge }.count }
    private var freezerCount: Int { supplies.filter { $0.storageLocation == .freezer }.count }
    private var cupboardCount: Int { supplies.filter { $0.storageLocation == .cupboard }.count }
    private var lowStockCount: Int { supplies.filter { $0.isLowStock }.count }
    private var expiringCount: Int { supplies.filter { $0.isExpired || $0.isAboutToExpire }.count }
    private var shoppingListCount: Int { supplies.filter { $0.isInShoppingList }.count }
    
    private var pantrySuggestion: PantryMealSuggestion? {
        let tone = PersonalityTone(rawValue: emberPersonalityTone) ?? .encouraging
        return PantryChefService.suggestMeal(from: supplies, tone: tone)
    }
    
    private var filteredSupplies: [SupplyItem] {
        var list = supplies
        
        let query = pantrySearchQuery.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !query.isEmpty {
            list = list.filter { $0.name.lowercased().contains(query) || $0.category.rawValue.lowercased().contains(query) }
        }
        
        switch selectedStorageFilter {
        case "Fridge":
            return list.filter { $0.storageLocation == .fridge }
        case "Freezer":
            return list.filter { $0.storageLocation == .freezer }
        case "Cupboard":
            return list.filter { $0.storageLocation == .cupboard }
        case "Low Stock":
            return list.filter { $0.isLowStock || $0.isExpired || $0.isAboutToExpire }
        case "Gym Stash":
            return list.filter { $0.category == .supplement || $0.category == .hydrationAid || $0.category == .equipment || $0.category == .recovery }
        default:
            return list
        }
    }
    
    private func cookAndLogSuggestion(_ suggestion: PantryMealSuggestion) {
        let log = FoodLog(
            name: suggestion.title,
            mealType: .lunch,
            calories: suggestion.calories,
            proteinGrams: suggestion.proteinGrams,
            carbsGrams: suggestion.carbsGrams,
            fatGrams: suggestion.fatGrams,
            timestamp: Date()
        )
        modelContext.insert(log)
        
        for req in suggestion.requiredItems {
            if let match = supplies.first(where: { $0.name.localizedCaseInsensitiveContains(req.pantryItemName) || req.pantryItemName.localizedCaseInsensitiveContains($0.name) }) {
                match.consume(amount: req.amountToDeduct)
            }
        }
        
        guard modelContext.safeSave(actionDescription: "cooking pantry meal") else { return }
        HapticFeedbackManager.shared.success()
        AppFeedbackService.shared.showSuccess("Cooked & Logged '\(suggestion.title)'! Deducted from Pantry.")
    }
    
    private var suppliesAndGearSection: some View {
        VStack(spacing: Spacing.md) {
            // A. Header Card with Quick Stats & Navigation
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("ACTIVE PANTRY & STASH")
                            .font(FitnessTheme.Typography.caption)
                            .foregroundStyle(SectionTheme.nutrition.accentColor)
                            .tracking(1.0)
                        Text("\(supplies.count) Items in Inventory")
                            .font(FitnessTheme.Typography.title3)
                            .foregroundStyle(.white)
                        
                        // Storage Counts Pill
                        HStack(spacing: 8) {
                            Text("❄️ \(fridgeCount) Fridge")
                            Text("• 🧊 \(freezerCount) Freezer")
                            Text("• 📦 \(cupboardCount) Cupboard")
                        }
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.6))
                        .padding(.top, 2)
                    }
                    
                    Spacer()
                    
                    // Buttons: Shopping List & Add Item
                    HStack(spacing: 8) {
                        Button {
                            showingShoppingList = true
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "cart.fill")
                                    .font(.system(size: 12))
                                if shoppingListCount > 0 {
                                    Text("\(shoppingListCount)")
                                        .font(.system(size: 10, weight: .black, design: .rounded))
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(Color(hex: "#FF8C00"), in: Capsule())
                                        .foregroundStyle(.black)
                                }
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(Color.white.opacity(0.08), in: Capsule())
                            .foregroundStyle(.white)
                        }
                        
                        Button {
                            showingAddSupplySheet = true
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "plus")
                                Text("Add Item")
                            }
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(Capsule().fill(SectionTheme.nutrition.accentColor))
                        }
                    }
                }
            }
            .padding(Spacing.md)
            .layeredGlass(accent: SectionTheme.nutrition.accentColor, cornerRadius: CornerRadius.md)
            
            // B. Low Stock / Expiring Alert Banner
            if lowStockCount > 0 || expiringCount > 0 {
                Button {
                    showingShoppingList = true
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(Color(hex: "#FF8C00"))
                            .font(.system(size: 16, weight: .bold))
                        
                        VStack(alignment: .leading, spacing: 1) {
                            Text("\(lowStockCount) item\(lowStockCount == 1 ? "" : "s") running low • \(expiringCount) expiring soon")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text("Tap to view your Smart Shopping List")
                                .font(.system(size: 10, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.6))
                        }
                        
                        Spacer()
                        
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Color.white.opacity(0.4))
                    }
                    .padding(12)
                    .background(Color(hex: "#FF8C00").opacity(0.12), in: RoundedRectangle(cornerRadius: CornerRadius.md))
                    .overlay(RoundedRectangle(cornerRadius: CornerRadius.md).stroke(Color(hex: "#FF8C00").opacity(0.3), lineWidth: 1))
                }
            }
            
            // C. Chef Ember Meal Suggestion (Rule: "You have chicken and rice, here's a meal that fits your protein today")
            if let suggestion = pantrySuggestion {
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Image(systemName: "flame.fill")
                            .foregroundStyle(Color(hex: "#FF8C00"))
                            .font(.system(size: 13, weight: .bold))
                        Text("CHEF EMBER'S MEAL SUGGESTION")
                            .font(.system(size: 10, weight: .black, design: .rounded))
                            .foregroundStyle(Color(hex: "#FF8C00"))
                            .tracking(1.0)
                        Spacer()
                        Text("IN PANTRY")
                            .font(.system(size: 9, weight: .black, design: .rounded))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color(hex: "#73F233").opacity(0.2), in: Capsule())
                            .foregroundStyle(Color(hex: "#73F233"))
                    }
                    
                    Text(suggestion.title)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    
                    Text(suggestion.description)
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.75))
                        .fixedSize(horizontal: false, vertical: true)
                    
                    HStack {
                        Text("\(suggestion.calories) kcal")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(Color(hex: "#73F233"))
                        Text("•")
                            .foregroundStyle(.secondary)
                        Text("+\(Int(suggestion.proteinGrams))g Protein")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.cyan)
                        Spacer()
                        
                        Button {
                            cookAndLogSuggestion(suggestion)
                        } label: {
                            HStack(spacing: 4) {
                                Image(systemName: "frying.pan.fill")
                                Text("Cook & Log (1-Tap)")
                            }
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color(hex: "#73F233"), in: Capsule())
                        }
                    }
                    .padding(.top, 2)
                }
                .padding(Spacing.md)
                .layeredGlass(accent: Color(hex: "#FF8C00"), cornerRadius: CornerRadius.md)
            }
            
            // D. Search & Filter Bar
            VStack(spacing: 8) {
                // Search Field
                HStack(spacing: 8) {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(Color.white.opacity(0.4))
                        .font(.system(size: 13))
                    TextField("Search pantry (chicken, eggs, rice, whey)...", text: $pantrySearchQuery)
                        .font(.system(size: 13, design: .rounded))
                        .foregroundStyle(.white)
                    if !pantrySearchQuery.isEmpty {
                        Button {
                            pantrySearchQuery = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(Color.white.opacity(0.4))
                                .font(.system(size: 13))
                        }
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
                
                // Filter Pills
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        storageFilterPill("All")
                        storageFilterPill("Fridge")
                        storageFilterPill("Freezer")
                        storageFilterPill("Cupboard")
                        storageFilterPill("Low Stock")
                        storageFilterPill("Gym Stash")
                    }
                    .padding(.vertical, 2)
                }
            }
            
            // E. Pantry Items List
            if filteredSupplies.isEmpty {
                VStack(spacing: 12) {
                    Image(systemName: "cabinet")
                        .font(.system(size: 36))
                        .foregroundStyle(Color.white.opacity(0.3))
                    Text(supplies.isEmpty ? "No Items in Pantry" : "No Matching Items")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text(supplies.isEmpty ? "Tap '+ Add Item' or enter a grocery sentence like 'bought 1 kg chicken and 6 eggs' to stock your pantry." : "Try clearing your search query or switching storage filters.")
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.5))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }
                .padding(32)
            } else {
                LazyVStack(spacing: 10) {
                    ForEach(filteredSupplies) { item in
                        PantryItemRowView(item: item)
                    }
                }
            }
        }
    }
    
    private func storageFilterPill(_ title: String) -> some View {
        Button {
            selectedStorageFilter = title
            HapticFeedbackManager.shared.selection()
        } label: {
            Text(title)
                .font(.system(size: 11, weight: selectedStorageFilter == title ? .bold : .medium, design: .rounded))
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    selectedStorageFilter == title ? SectionTheme.nutrition.accentColor : Color.white.opacity(0.06),
                    in: Capsule()
                )
                .foregroundStyle(selectedStorageFilter == title ? .black : .white)
        }
    }
}

