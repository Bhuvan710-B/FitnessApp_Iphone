import SwiftUI
import SwiftData

public struct AddPantryItemSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SupplyItem.name) private var existingPantry: [SupplyItem]
    
    // NLP / Quick Haul Input
    @State private var naturalLanguageInput: String = ""
    @State private var parsedHaulItems: [ParsedPantryItem] = []
    
    // Custom Form State
    @State private var name: String = ""
    @State private var category: SupplyCategory = .meatAndEggs
    @State private var storageLocation: StorageLocation = .fridge
    @State private var quantity: Double = 1.0
    @State private var unit: String = "kg"
    @State private var restockThreshold: Double = 0.5
    @State private var hasExpiryDate: Bool = false
    @State private var expiryDate: Date = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
    @State private var proteinPerServing: Double = 25.0
    @State private var carbsPerServing: Double = 0.0
    @State private var fatPerServing: Double = 2.0
    @State private var notes: String = ""
    @State private var selectedTab: Int = 0 // 0 = Quick Add / Haul, 1 = Custom Item
    
    private var calculatedCalories: Int {
        Int(round((proteinPerServing * 4.0) + (carbsPerServing * 4.0) + (fatPerServing * 9.0)))
    }
    
    public init() {}
    
    public var body: some View {
        NavigationStack {
            Form {
                // Segment Mode Switcher
                Section {
                    Picker("Mode", selection: $selectedTab) {
                        Text("Quick Add & Haul").tag(0)
                        Text("Custom Item").tag(1)
                    }
                    .pickerStyle(.segmented)
                }
                
                if selectedTab == 0 {
                    // Conversational Haul Sentence Input
                    Section {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: "sparkles")
                                    .foregroundStyle(Color(hex: "#73F233"))
                                Text("Type or paste your grocery haul")
                                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white)
                            }
                            
                            TextField("e.g. bought 1 kg chicken and 6 eggs", text: $naturalLanguageInput)
                                .font(.system(size: 14, design: .rounded))
                                .submitLabel(.done)
                                .onSubmit {
                                    hideKeyboard()
                                }
                                .padding(10)
                                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
                                .onChange(of: naturalLanguageInput) { _, newValue in
                                    parsedHaulItems = PantryNLPParser.parseGrocerySentence(newValue)
                                }
                            
                            // Example prompt pills
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 6) {
                                    examplePill("bought 1 kg chicken and 6 eggs")
                                    examplePill("2 cartons milk and 500g paneer")
                                    examplePill("bought 2kg rice and 500g oats")
                                    examplePill("1 tub whey protein, 6 bananas")
                                }
                                .padding(.vertical, 2)
                            }
                            
                            // Parsed Results Preview
                            if !parsedHaulItems.isEmpty {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text("PARSED ITEMS (\(parsedHaulItems.count))")
                                        .font(.system(size: 10, weight: .black, design: .rounded))
                                        .foregroundStyle(Color.cyan)
                                    
                                    ForEach(parsedHaulItems) { item in
                                        HStack {
                                            Image(systemName: item.category.icon)
                                                .foregroundStyle(Color.cyan)
                                                .frame(width: 20)
                                            Text(item.name)
                                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                                .foregroundStyle(.white)
                                            Spacer()
                                            Text("\(formatQty(item.quantity)) \(item.unit)")
                                                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                                                .foregroundStyle(Color(hex: "#73F233"))
                                            Text("• \(item.storageLocation.rawValue)")
                                                .font(.system(size: 11, design: .rounded))
                                                .foregroundStyle(.secondary)
                                        }
                                        .padding(.vertical, 3)
                                    }
                                    
                                    Button {
                                        saveParsedHaul()
                                    } label: {
                                        HStack {
                                            Image(systemName: "plus.circle.fill")
                                            Text("Add All \(parsedHaulItems.count) to Pantry")
                                        }
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                        .foregroundStyle(.black)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(Color(hex: "#73F233"), in: RoundedRectangle(cornerRadius: 10))
                                    }
                                    .padding(.top, 4)
                                }
                                .padding(10)
                                .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
                            }
                        }
                        .padding(.vertical, 4)
                    } header: {
                        Text("Grocery Sentence Haul")
                    }
                    
                    // Quick-Add Staples Carousel
                    Section("Common Pantry Staples (1-Tap Add)") {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                staplePill("Chicken Breast", cat: .meatAndEggs, loc: .fridge, qty: 1, u: "kg", p: 46, c: 0, f: 5)
                                staplePill("Whole Eggs", cat: .meatAndEggs, loc: .fridge, qty: 12, u: "eggs", p: 6.3, c: 0.4, f: 5)
                                staplePill("Fresh Paneer", cat: .meatAndEggs, loc: .fridge, qty: 500, u: "g", p: 18, c: 3.5, f: 14)
                                staplePill("White Rice", cat: .grainsAndFlour, loc: .cupboard, qty: 2, u: "kg", p: 4.2, c: 45, f: 0.5)
                                staplePill("Rolled Oats", cat: .grainsAndFlour, loc: .cupboard, qty: 1, u: "kg", p: 5, c: 27, f: 2.5)
                                staplePill("Whole Milk", cat: .dairy, loc: .fridge, qty: 1, u: "L", p: 8, c: 12, f: 8)
                                staplePill("Greek Yogurt", cat: .dairy, loc: .fridge, qty: 500, u: "g", p: 17, c: 6, f: 0.5)
                                staplePill("Fresh Bananas", cat: .fruit, loc: .cupboard, qty: 6, u: "pcs", p: 1.1, c: 25, f: 0.3)
                                staplePill("Fresh Spinach", cat: .vegetables, loc: .fridge, qty: 250, u: "g", p: 2.5, c: 4, f: 0.3)
                                staplePill("Extra Virgin Olive Oil", cat: .oilsAndSpices, loc: .cupboard, qty: 500, u: "ml", p: 0, c: 0, f: 14)
                                staplePill("Whey Protein Isolate", cat: .supplement, loc: .cupboard, qty: 30, u: "scoops", p: 27, c: 1, f: 0.5)
                                staplePill("Creatine Monohydrate", cat: .supplement, loc: .cupboard, qty: 60, u: "servings", p: 0, c: 0, f: 0)
                            }
                            .padding(.vertical, 4)
                        }
                    }
                }
                
                // Section: Custom Item Details
                if selectedTab == 1 {
                    Section("Item Information") {
                        TextField("Item Name (e.g. Chicken Breast, Paneer)", text: $name)
                        
                        Picker("Category", selection: $category) {
                            ForEach(SupplyCategory.allCases, id: \.self) { cat in
                                Label(cat.rawValue, systemImage: cat.icon).tag(cat)
                            }
                        }
                        
                        Picker("Storage Location", selection: $storageLocation) {
                            ForEach(StorageLocation.allCases, id: \.self) { loc in
                                Label(loc.rawValue, systemImage: loc.icon).tag(loc)
                            }
                        }
                    }
                    
                    Section("Quantity & Stock Level") {
                        HStack {
                            Text("Current Quantity")
                            Spacer()
                            TextField("1", value: $quantity, format: .number)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 80)
                                .onChange(of: quantity) { _, newVal in
                                    if newVal < 0 { quantity = 0 }
                                    else if newVal > 100000 { quantity = 100000 }
                                }
                        }
                        
                        Picker("Unit", selection: $unit) {
                            Text("kg").tag("kg")
                            Text("g").tag("g")
                            Text("pcs / eggs").tag("pcs")
                            Text("L").tag("L")
                            Text("ml").tag("ml")
                            Text("scoops").tag("scoops")
                            Text("servings").tag("servings")
                            Text("packs").tag("packs")
                            Text("loaves").tag("loaves")
                        }
                        
                        HStack {
                            Text("Running Low Alert Level")
                            Spacer()
                            TextField("0.5", value: $restockThreshold, format: .number)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 60)
                                .onChange(of: restockThreshold) { _, newVal in
                                    if newVal < 0 { restockThreshold = 0 }
                                    else if newVal > 10000 { restockThreshold = 10000 }
                                }
                            Text(unit).foregroundStyle(.secondary)
                        }
                    }
                    
                    Section("Freshness & Expiry (Optional)") {
                        Toggle("Track Expiry Date", isOn: $hasExpiryDate)
                        if hasExpiryDate {
                            DatePicker("Expiry Date", selection: $expiryDate, displayedComponents: .date)
                        }
                    }
                    
                    Section("Nutrition Per Standard Serving (Auto-Computed)") {
                        HStack {
                            Text("Protein (4 kcal/g)")
                            Spacer()
                            TextField("0", value: $proteinPerServing, format: .number)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 60)
                                .onChange(of: proteinPerServing) { _, newVal in
                                    if newVal < 0 { proteinPerServing = 0 }
                                    else if newVal > 500 { proteinPerServing = 500 }
                                }
                            Text("g").foregroundStyle(.secondary)
                        }
                        
                        HStack {
                            Text("Carbs (4 kcal/g)")
                            Spacer()
                            TextField("0", value: $carbsPerServing, format: .number)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 60)
                                .onChange(of: carbsPerServing) { _, newVal in
                                    if newVal < 0 { carbsPerServing = 0 }
                                    else if newVal > 1000 { carbsPerServing = 1000 }
                                }
                            Text("g").foregroundStyle(.secondary)
                        }
                        
                        HStack {
                            Text("Fat (9 kcal/g)")
                            Spacer()
                            TextField("0", value: $fatPerServing, format: .number)
                                .keyboardType(.decimalPad)
                                .multilineTextAlignment(.trailing)
                                .frame(width: 60)
                                .onChange(of: fatPerServing) { _, newVal in
                                    if newVal < 0 { fatPerServing = 0 }
                                    else if newVal > 300 { fatPerServing = 300 }
                                }
                            Text("g").foregroundStyle(.secondary)
                        }
                        
                        HStack {
                            Text("Computed Calories")
                                .font(.system(size: 13, weight: .bold))
                            Spacer()
                            Text("\(calculatedCalories) kcal")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(Color(hex: "#73F233"))
                        }
                    }
                    
                    Section("Notes") {
                        TextField("e.g. Brand, specific shelf, organic", text: $notes)
                    }
                }
            }
            .scrollDismissesKeyboard(.immediately)
            .dismissKeyboardOnTap()
            .navigationTitle(selectedTab == 0 ? "Add to Pantry" : "New Pantry Item")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                if selectedTab == 1 {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Save") {
                            hideKeyboard()
                            DispatchQueue.main.async {
                                saveCustomItem()
                            }
                        }
                        .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                        .fontWeight(.bold)
                        .foregroundStyle(Color.cyan)
                    }
                }
                
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        hideKeyboard()
                    }
                    .font(.system(size: 14, weight: .bold))
                }
            }
            .onAppear {
                let args = ProcessInfo.processInfo.arguments
                if args.contains("-testHaulSentence") {
                    naturalLanguageInput = "bought 1 kg chicken and 6 eggs"
                    parsedHaulItems = PantryNLPParser.parseGrocerySentence(naturalLanguageInput)
                } else if args.contains("-testCustomItemTab") {
                    selectedTab = 1
                    name = "Fresh Paneer"
                    category = .meatAndEggs
                    storageLocation = .fridge
                    quantity = 500
                    unit = "g"
                    restockThreshold = 100
                    hasExpiryDate = true
                    proteinPerServing = 18.0
                    carbsPerServing = 3.5
                    fatPerServing = 14.0
                }
            }
        }
    }
    
    private func examplePill(_ text: String) -> some View {
        Button {
            naturalLanguageInput = text
            parsedHaulItems = PantryNLPParser.parseGrocerySentence(text)
        } label: {
            Text("\"\(text)\"")
                .font(.system(size: 11, design: .rounded))
                .foregroundStyle(Color.cyan)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.cyan.opacity(0.12), in: Capsule())
        }
    }
    
    private func staplePill(
        _ itemName: String,
        cat: SupplyCategory,
        loc: StorageLocation,
        qty: Double,
        u: String,
        p: Double,
        c: Double,
        f: Double
    ) -> some View {
        Button {
            if let existing = findMatchingPantryItem(for: itemName),
               mergeOrRestock(existing: existing, addedQuantity: qty, addedUnit: u, protein: p, carbs: c, fat: f, notes: "") {
                guard modelContext.safeSave(actionDescription: "restocking staple in pantry") else { return }
                HapticFeedbackManager.shared.success()
                AppFeedbackService.shared.showSuccess("Restocked +\(formatQty(qty)) \(u) \(existing.name)!")
                dismiss()
                return
            }
            let item = SupplyItem(
                name: itemName,
                category: cat,
                storageLocation: loc,
                currentQuantity: qty,
                totalCapacity: qty,
                unit: u,
                restockThreshold: qty * 0.25,
                expiryDate: loc == .fridge ? Calendar.current.date(byAdding: .day, value: 7, to: Date()) : nil,
                caloriesPerServing: Int(round((p * 4) + (c * 4) + (f * 9))),
                proteinPerServing: p,
                carbsPerServing: c,
                fatPerServing: f
            )
            modelContext.insert(item)
            guard modelContext.safeSave(actionDescription: "adding staple to pantry") else { return }
            HapticFeedbackManager.shared.success()
            AppFeedbackService.shared.showSuccess("Added \(itemName) to your Pantry!")
            dismiss()
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Image(systemName: cat.icon)
                        .font(.system(size: 12))
                        .foregroundStyle(Color(hex: "#73F233"))
                    Spacer()
                    Text(loc.rawValue)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.secondary)
                }
                Text(itemName)
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text("\(formatQty(qty)) \(u) • +\(Int(p))g P")
                    .font(.system(size: 10, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.6))
            }
            .padding(8)
            .frame(width: 140)
            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.08), lineWidth: 1))
        }
    }
    
    private func findMatchingPantryItem(for targetName: String) -> SupplyItem? {
        if let exact = existingPantry.first(where: { $0.name.localizedCaseInsensitiveCompare(targetName) == .orderedSame }) {
            return exact
        }
        return existingPantry.first(where: {
            $0.name.localizedCaseInsensitiveContains(targetName) || targetName.localizedCaseInsensitiveContains($0.name)
        })
    }
    
    /// Merges added quantity into an existing pantry item using unit conversion when compatible.
    /// Returns `true` if merged into `existing`, or `false` if units are incompatible and item still has stock (caller should insert separately).
    @discardableResult
    private func mergeOrRestock(
        existing: SupplyItem,
        addedQuantity: Double,
        addedUnit: String,
        protein: Double,
        carbs: Double,
        fat: Double,
        notes: String
    ) -> Bool {
        if let convertedAmount = SupplyItem.convertQuantity(addedQuantity, from: addedUnit, to: existing.unit) {
            existing.restock(amount: convertedAmount)
        } else if existing.currentQuantity <= 0 {
            existing.unit = SupplyItem.normalizedUnit(addedUnit)
            existing.totalCapacity = max(addedQuantity, 1.0)
            existing.restockThreshold = max(0.25, addedQuantity * 0.25)
            existing.restock(amount: addedQuantity)
        } else {
            return false
        }
        
        if existing.storageLocation == .fridge && (existing.isExpired || existing.isAboutToExpire || existing.expiryDate == nil) {
            existing.expiryDate = Calendar.current.date(byAdding: .day, value: 7, to: Date())
        }
        if existing.proteinPerServing == 0 && protein > 0 {
            existing.proteinPerServing = protein
            existing.carbsPerServing = carbs
            existing.fatPerServing = fat
            existing.caloriesPerServing = Int(round((protein * 4.0) + (carbs * 4.0) + (fat * 9.0)))
        }
        if !notes.isEmpty && existing.notes.isEmpty {
            existing.notes = notes
        }
        return true
    }
    
    private func saveParsedHaul() {
        guard !parsedHaulItems.isEmpty else { return }
        for parsed in parsedHaulItems {
            if let existing = findMatchingPantryItem(for: parsed.name),
               mergeOrRestock(
                   existing: existing,
                   addedQuantity: parsed.quantity,
                   addedUnit: parsed.unit,
                   protein: parsed.proteinPerServing,
                   carbs: parsed.carbsPerServing,
                   fat: parsed.fatPerServing,
                   notes: parsed.notes
               ) {
                continue
            }
            let newItem = SupplyItem(
                name: parsed.name,
                category: parsed.category,
                storageLocation: parsed.storageLocation,
                currentQuantity: parsed.quantity,
                totalCapacity: max(parsed.quantity, 1.0),
                unit: parsed.unit,
                restockThreshold: parsed.restockThreshold,
                expiryDate: parsed.storageLocation == .fridge ? Calendar.current.date(byAdding: .day, value: 7, to: Date()) : nil,
                caloriesPerServing: parsed.caloriesPerServing,
                proteinPerServing: parsed.proteinPerServing,
                carbsPerServing: parsed.carbsPerServing,
                fatPerServing: parsed.fatPerServing,
                notes: parsed.notes
            )
            modelContext.insert(newItem)
        }
        guard modelContext.safeSave(actionDescription: "saving grocery haul") else { return }
        hideKeyboard()
        HapticFeedbackManager.shared.success()
        AppFeedbackService.shared.showSuccess("Added \(parsedHaulItems.count) item\(parsedHaulItems.count == 1 ? "" : "s") to your Pantry!")
        dismiss()
    }
    
    private func saveCustomItem() {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }
        
        let safeQuantity = max(0, min(100000, quantity))
        let safeThreshold = max(0, min(10000, restockThreshold))
        let safeProtein = max(0, min(500, proteinPerServing))
        let safeCarbs = max(0, min(1000, carbsPerServing))
        let safeFat = max(0, min(300, fatPerServing))
        let safeCal = Int(round((safeProtein * 4.0) + (safeCarbs * 4.0) + (safeFat * 9.0)))
        
        let newItem = SupplyItem(
            name: trimmedName,
            category: category,
            storageLocation: storageLocation,
            currentQuantity: safeQuantity,
            totalCapacity: max(safeQuantity, 1.0),
            unit: unit,
            restockThreshold: safeThreshold,
            expiryDate: hasExpiryDate ? expiryDate : nil,
            caloriesPerServing: safeCal,
            proteinPerServing: safeProtein,
            carbsPerServing: safeCarbs,
            fatPerServing: safeFat,
            notes: notes
        )
        modelContext.insert(newItem)
        guard modelContext.safeSave(actionDescription: "saving custom pantry item") else { return }
        hideKeyboard()
        HapticFeedbackManager.shared.success()
        AppFeedbackService.shared.showSuccess("Saved '\(trimmedName)' to Pantry!")
        dismiss()
    }
    
    private func formatQty(_ val: Double) -> String {
        SupplyItem.formatQuantity(val)
    }
}

// Compatibility wrapper for any legacy AddSupplySheet calls
public struct AddSupplySheet: View {
    public init() {}
    public var body: some View {
        AddPantryItemSheet()
    }
}
