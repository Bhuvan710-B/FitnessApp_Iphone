import SwiftUI
import SwiftData

public struct NutritionDashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \FoodLog.timestamp, order: .reverse) private var foodLogs: [FoodLog]
    @Query private var userProfiles: [UserProfile]
    
    @State private var showingAddMealSheet: Bool = false
    
    private var userProfile: UserProfile {
        userProfiles.first ?? UserProfile()
    }
    
    private var todayEntries: [FoodLog] {
        let calendar = Calendar.current
        return foodLogs.filter { calendar.isDateInToday($0.timestamp) }
    }
    
    private var totalCalories: Int {
        todayEntries.reduce(0) { $0 + $1.calories }
    }
    private var totalProtein: Double {
        todayEntries.reduce(0.0) { $0 + $1.proteinGrams }
    }
    private var totalCarbs: Double {
        todayEntries.reduce(0.0) { $0 + $1.carbsGrams }
    }
    private var totalFat: Double {
        todayEntries.reduce(0.0) { $0 + $1.fatGrams }
    }
    
    public init() {}
    
    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.xl) {
                    // Hero Ceramic Plate Illustration & Calorie Core
                    PlateIllustrationView(
                        proteinGrams: totalProtein,
                        carbsGrams: totalCarbs,
                        fatGrams: totalFat,
                        targetCalories: userProfile.dailyCalorieTarget,
                        currentCalories: totalCalories
                    )
                    
                    // Macro Pouring Stacked Bars
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("Macronutrient Targets")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        
                        MacroPouringBarsView(
                            protein: totalProtein,
                            proteinTarget: userProfile.dailyProteinTargetGrams,
                            carbs: totalCarbs,
                            carbsTarget: userProfile.dailyCarbsTargetGrams,
                            fat: totalFat,
                            fatTarget: userProfile.dailyFatTargetGrams
                        )
                    }
                    .padding(Spacing.md)
                    .layeredGlass(accent: SectionTheme.nutrition.accentColor)
                    
                    // Add Food CTA
                    Button {
                        showingAddMealSheet = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "plus.circle.fill")
                            Text("Log Meal or Food Item")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Spacing.md)
                        .background(SectionTheme.nutrition.accentColor)
                        .foregroundStyle(.black)
                        .clipShape(Capsule())
                        .shadow(color: SectionTheme.nutrition.accentColor.opacity(0.35), radius: 10, x: 0, y: 5)
                    }
                    
                    // Logged Meals Today
                    mealsList
                }
                .padding(.horizontal, Spacing.md)
                .padding(.top, Spacing.xs)
                .padding(.bottom, 96)
            }
            .scrollIndicators(.hidden)
            .navigationTitle("Nutrition")
            .sheet(isPresented: $showingAddMealSheet) {
                AddMealSheet()
            }
        }
    }
    
    private var mealsList: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text("Today's Food Log")
                .font(.system(size: 15, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            
            if todayEntries.isEmpty {
                Text("No meals logged yet today.")
                    .font(.system(size: 13, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.5))
                    .padding(Spacing.md)
            } else {
                ForEach(todayEntries) { meal in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(meal.name)
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text("\(Int(meal.proteinGrams))g P • \(Int(meal.carbsGrams))g C • \(Int(meal.fatGrams))g F")
                                .font(.system(size: 11, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.5))
                        }
                        Spacer()
                        Text("\(meal.calories) kcal")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(SectionTheme.nutrition.accentColor)
                    }
                    .padding(Spacing.md)
                    .layeredGlass(accent: SectionTheme.nutrition.accentColor, cornerRadius: CornerRadius.md)
                }
            }
        }
    }
}
