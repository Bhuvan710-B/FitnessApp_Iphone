import SwiftUI
import SwiftData

public struct PantryShoppingListView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SupplyItem.name) private var allSupplies: [SupplyItem]
    
    @State private var customItemName: String = ""
    @State private var customItemCategory: SupplyCategory = .vegetables
    @State private var showingCustomAdd: Bool = false
    
    private var shoppingItems: [SupplyItem] {
        allSupplies.filter { $0.isInShoppingList }
    }
    
    private var tickedCount: Int {
        shoppingItems.filter { $0.isTickedInShoppingList }.count
    }
    
    public init() {}
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Header summary banner
                    headerBanner
                        .padding(.horizontal, 16)
                        .padding(.top, 12)
                        .padding(.bottom, 8)
                    
                    // Quick add bar
                    quickAddBar
                        .padding(.horizontal, 16)
                        .padding(.bottom, 12)
                    
                    // List
                    if shoppingItems.isEmpty {
                        emptyShoppingState
                    } else {
                        List {
                            Section {
                                ForEach(shoppingItems) { item in
                                    shoppingItemRow(item)
                                        .listRowBackground(Color.white.opacity(0.04))
                                        .listRowSeparatorTint(Color.white.opacity(0.08))
                                }
                                .onDelete(perform: deleteItems)
                            } header: {
                                HStack {
                                    Text("ITEMS TO RESTOCK (\(shoppingItems.count))")
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .foregroundStyle(Color.white.opacity(0.6))
                                    Spacer()
                                    Text("Tap to check off")
                                        .font(.system(size: 10, design: .rounded))
                                        .foregroundStyle(Color.cyan)
                                }
                            }
                        }
                        .listStyle(.insetGrouped)
                        .scrollContentBackground(.hidden)
                        .scrollDismissesKeyboard(.immediately)
                    }
                    
                    // Bottom restock action bar
                    if tickedCount > 0 {
                        restockActionBar
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(Color.black.opacity(0.85))
                    }
                }
            }
            .dismissKeyboardOnTap()
            .navigationTitle("Pantry Shopping List")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        hideKeyboard()
                        dismiss()
                    }
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.cyan)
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
                if ProcessInfo.processInfo.arguments.contains("-testShoppingWithItems") {
                    if !allSupplies.contains(where: { $0.name == "Fresh Spinach" }) {
                        let spin = SupplyItem(
                            name: "Fresh Spinach",
                            category: .vegetables,
                            storageLocation: .fridge,
                            currentQuantity: 50,
                            totalCapacity: 250,
                            unit: "g",
                            restockThreshold: 100,
                            expiryDate: Calendar.current.date(byAdding: .day, value: 2, to: Date())
                        )
                        spin.isTickedInShoppingList = false
                        modelContext.insert(spin)
                    }
                    if !allSupplies.contains(where: { $0.name == "Whole Eggs" }) {
                        let eggs = SupplyItem(
                            name: "Whole Eggs",
                            category: .meatAndEggs,
                            storageLocation: .fridge,
                            currentQuantity: 2,
                            totalCapacity: 12,
                            unit: "eggs",
                            restockThreshold: 4
                        )
                        eggs.isTickedInShoppingList = true
                        modelContext.insert(eggs)
                    }
                    _ = modelContext.safeSave(actionDescription: "seeding test shopping items")
                }
            }
        }
    }
    
    private var headerBanner: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color(hex: "#FF8C00").opacity(0.18))
                    .frame(width: 44, height: 44)
                
                Image(systemName: "cart.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(Color(hex: "#FF8C00"))
            }
            
            VStack(alignment: .leading, spacing: 3) {
                Text("GROCERY & RESTOCK RADAR")
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .foregroundStyle(Color(hex: "#FF8C00"))
                    .tracking(1.0)
                
                let lowCount = shoppingItems.filter { $0.isLowStock }.count
                let expCount = shoppingItems.filter { $0.isExpired || $0.isAboutToExpire }.count
                
                Text("\(shoppingItems.count) items need attention")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                
                Text("\(lowCount) running low • \(expCount) expiring or expired")
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.6))
            }
            Spacer()
        }
        .padding(12)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.08), lineWidth: 1))
    }
    
    private var quickAddBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "plus.circle.fill")
                .foregroundStyle(Color.cyan)
                .font(.system(size: 16))
            
            TextField("Add item to grocery list (e.g. Avocado, Spinach)...", text: $customItemName)
                .font(.system(size: 13, design: .rounded))
                .foregroundStyle(.white)
                .submitLabel(.done)
                .onSubmit {
                    addCustomItem()
                }
            
            if !customItemName.trimmingCharacters(in: .whitespaces).isEmpty {
                Button("Add") {
                    addCustomItem()
                }
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(.black)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.cyan, in: Capsule())
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
    }
    
    private func shoppingItemRow(_ item: SupplyItem) -> some View {
        Button {
            withAnimation(.spring(response: 0.3)) {
                item.isTickedInShoppingList.toggle()
                _ = modelContext.safeSave(actionDescription: "updating shopping checklist")
            }
            HapticFeedbackManager.shared.lightImpact()
        } label: {
            HStack(spacing: 12) {
                // Checkbox
                Image(systemName: item.isTickedInShoppingList ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 22))
                    .foregroundStyle(item.isTickedInShoppingList ? Color(hex: "#73F233") : Color.white.opacity(0.3))
                
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(item.name)
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(item.isTickedInShoppingList ? Color.white.opacity(0.4) : .white)
                            .strikethrough(item.isTickedInShoppingList, color: Color.white.opacity(0.4))
                        
                        Text("• \(item.storageLocation.rawValue)")
                            .font(.system(size: 11, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.45))
                    }
                    
                    HStack(spacing: 6) {
                        if item.isLowStock {
                            Text("LOW: \(formatQty(item.currentQuantity)) \(item.unit) left")
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundStyle(Color(hex: "#FF8C00"))
                        }
                        
                        if let expiryText = item.expiryStatusText {
                            Text("• \(expiryText)")
                                .font(.system(size: 10, weight: .medium, design: .rounded))
                                .foregroundStyle(item.isExpired ? Color.red : (item.isAboutToExpire ? Color.yellow : Color.white.opacity(0.5)))
                        }
                    }
                }
                
                Spacer()
                
                // Restock Target
                Text("Buy +\(formatQty(item.totalCapacity > 0 ? item.totalCapacity : 1)) \(item.unit)")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.cyan.opacity(0.8))
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
    
    private func formatQty(_ val: Double) -> String {
        SupplyItem.formatQuantity(val)
    }
    
    private var restockActionBar: some View {
        Button {
            restockAllTicked()
        } label: {
            HStack {
                Image(systemName: "cart.badge.plus")
                    .font(.system(size: 16, weight: .bold))
                Text("Restock \(tickedCount) Ticked Item\(tickedCount > 1 ? "s" : "") to Pantry")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
            }
            .foregroundStyle(.black)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(Color(hex: "#73F233"), in: RoundedRectangle(cornerRadius: 14))
            .shadow(color: Color(hex: "#73F233").opacity(0.4), radius: 8, x: 0, y: 4)
        }
    }
    
    private var emptyShoppingState: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "checkmark.seal.fill")
                .font(.system(size: 48))
                .foregroundStyle(Color(hex: "#73F233"))
            
            Text("Pantry is Fully Stocked")
                .font(.system(size: 18, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            
            Text("All groceries and supplements are adequately stocked with nothing expired. Use the bar above to add anything you plan to pick up.")
                .font(.system(size: 12, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            
            Spacer()
        }
    }
    
    private func addCustomItem() {
        let name = customItemName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        
        let parsed = PantryNLPParser.parseGrocerySentence(name).first
        let newItem = SupplyItem(
            name: parsed?.name ?? name,
            category: parsed?.category ?? .vegetables,
            storageLocation: parsed?.storageLocation ?? .fridge,
            currentQuantity: 0, // Starts at 0 so it appears on the shopping list!
            totalCapacity: parsed?.quantity ?? 1,
            unit: parsed?.unit ?? "pcs",
            restockThreshold: 1,
            caloriesPerServing: parsed?.caloriesPerServing ?? 0,
            proteinPerServing: parsed?.proteinPerServing ?? 0,
            carbsPerServing: parsed?.carbsPerServing ?? 0,
            fatPerServing: parsed?.fatPerServing ?? 0
        )
        newItem.isTickedInShoppingList = false
        modelContext.insert(newItem)
        guard modelContext.safeSave(actionDescription: "adding item to shopping list") else { return }
        
        customItemName = ""
        hideKeyboard()
        HapticFeedbackManager.shared.lightImpact()
    }
    
    private func restockAllTicked() {
        var count = 0
        for item in shoppingItems where item.isTickedInShoppingList {
            let addAmount = item.totalCapacity > 0 ? item.totalCapacity : 1.0
            item.restock(amount: addAmount)
            item.isTickedInShoppingList = false
            switch item.storageLocation {
            case .fridge:
                item.expiryDate = Calendar.current.date(byAdding: .day, value: 7, to: Date())
            case .freezer:
                item.expiryDate = Calendar.current.date(byAdding: .day, value: 60, to: Date())
            case .cupboard:
                if item.expiryDate != nil {
                    item.expiryDate = Calendar.current.date(byAdding: .day, value: 30, to: Date())
                }
            }
            count += 1
        }
        guard modelContext.safeSave(actionDescription: "restocking ticked items") else { return }
        HapticFeedbackManager.shared.success()
        AppFeedbackService.shared.showSuccess("Restocked \(count) items to your Pantry!")
    }
    
    private func deleteItems(at offsets: IndexSet) {
        for index in offsets {
            let item = shoppingItems[index]
            modelContext.delete(item)
        }
        _ = modelContext.safeSave(actionDescription: "removing shopping list item")
    }
}
