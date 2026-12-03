import SwiftUI
import SwiftData

public struct EditMealSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable var meal: FoodLog
    
    @State private var name: String = ""
    @State private var calories: Int = 0
    @State private var protein: Double = 0.0
    @State private var carbs: Double = 0.0
    @State private var fat: Double = 0.0
    
    @State private var showingDeleteConfirmation: Bool = false
    
    public init(meal: FoodLog) {
        self.meal = meal
    }
    
    private var calculatedCalories: Int {
        Int(round((protein * 4.0) + (carbs * 4.0) + (fat * 9.0)))
    }
    
    public var body: some View {
        NavigationStack {
            Form {
                Section("Meal Details") {
                    TextField("Meal Name", text: $name)
                    HStack {
                        Text("Calories")
                        Spacer()
                        TextField("0", value: $calories, format: .number)
                            .keyboardType(.numberPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 80)
                            .onChange(of: calories) { _, newVal in
                                if newVal < 0 { calories = 0 }
                                else if newVal > 10000 { calories = 10000 }
                            }
                        Text("kcal").foregroundStyle(.secondary)
                    }
                }
                
                Section("Macronutrients") {
                    HStack {
                        Text("Protein (4 kcal/g)")
                        Spacer()
                        TextField("0", value: $protein, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 60)
                            .onChange(of: protein) { _, newVal in
                                if newVal < 0 { protein = 0 }
                                else if newVal > 500 { protein = 500 }
                            }
                        Text("g").foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Carbohydrates (4 kcal/g)")
                        Spacer()
                        TextField("0", value: $carbs, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 60)
                            .onChange(of: carbs) { _, newVal in
                                if newVal < 0 { carbs = 0 }
                                else if newVal > 1000 { carbs = 1000 }
                            }
                        Text("g").foregroundStyle(.secondary)
                    }
                    HStack {
                        Text("Fat (9 kcal/g)")
                        Spacer()
                        TextField("0", value: $fat, format: .number)
                            .keyboardType(.decimalPad)
                            .multilineTextAlignment(.trailing)
                            .frame(width: 60)
                            .onChange(of: fat) { _, newVal in
                                if newVal < 0 { fat = 0 }
                                else if newVal > 300 { fat = 300 }
                            }
                        Text("g").foregroundStyle(.secondary)
                    }
                    
                    HStack {
                        Text("Computed from Macros")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Use \(calculatedCalories) kcal") {
                            calories = calculatedCalories
                        }
                        .font(.caption.bold())
                        .foregroundStyle(SectionTheme.nutrition.accentColor)
                    }
                }
                
                Section {
                    Button(role: .destructive) {
                        showingDeleteConfirmation = true
                    } label: {
                        HStack {
                            Spacer()
                            Image(systemName: "trash.fill")
                            Text("Delete Meal")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                            Spacer()
                        }
                    }
                }
            }
            .scrollDismissesKeyboard(.immediately)
            .dismissKeyboardOnTap()
            .navigationTitle("Edit Meal")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        hideKeyboard()
                        DispatchQueue.main.async {
                            saveChanges()
                        }
                    }
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(SectionTheme.nutrition.accentColor)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        hideKeyboard()
                    }
                    .font(.system(size: 14, weight: .bold))
                }
            }
            .confirmationDialog("Delete Meal?", isPresented: $showingDeleteConfirmation, titleVisibility: .visible) {
                Button("Delete Meal", role: .destructive) {
                    deleteMealWithUndo()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("Are you sure you want to delete '\(meal.name)'? You can undo this action.")
            }
            .onAppear {
                name = meal.name
                calories = meal.calories
                protein = meal.proteinGrams
                carbs = meal.carbsGrams
                fat = meal.fatGrams
            }
        }
    }
    
    private func saveChanges() {
        meal.name = name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Meal" : name
        meal.calories = max(0, min(10000, calories))
        meal.proteinGrams = max(0, min(500, protein))
        meal.carbsGrams = max(0, min(1000, carbs))
        meal.fatGrams = max(0, min(300, fat))
        
        if modelContext.safeSave(actionDescription: "updating meal") {
            HapticFeedbackManager.shared.success()
            dismiss()
        }
    }
    
    private func deleteMealWithUndo() {
        let context = modelContext
        let deletedName = meal.name
        let deletedTypeStr = meal.mealType
        let deletedCal = meal.calories
        let deletedP = meal.proteinGrams
        let deletedC = meal.carbsGrams
        let deletedF = meal.fatGrams
        let deletedTime = meal.timestamp
        
        modelContext.delete(meal)
        if modelContext.safeSave(actionDescription: "deleting meal") {
            dismiss()
            AppFeedbackService.shared.showUndo("Deleted '\(deletedName)'") {
                let restored = FoodLog(
                    name: deletedName,
                    mealType: MealType(rawValue: deletedTypeStr) ?? .breakfast,
                    calories: deletedCal,
                    proteinGrams: deletedP,
                    carbsGrams: deletedC,
                    fatGrams: deletedF,
                    timestamp: deletedTime
                )
                restored.mealType = deletedTypeStr
                context.insert(restored)
                _ = context.safeSave(actionDescription: "restoring deleted meal")
            }
        }
    }
}
