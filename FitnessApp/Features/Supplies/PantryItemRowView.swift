import SwiftUI
import SwiftData

public struct PantryItemRowView: View {
    @Bindable var item: SupplyItem
    @Environment(\.modelContext) private var modelContext
    
    public init(item: SupplyItem) {
        self.item = item
    }
    
    public var body: some View {
        HStack(spacing: 12) {
            // Category Icon Badge
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(iconBackgroundColor)
                    .frame(width: 44, height: 44)
                
                Image(systemName: item.category.icon)
                    .foregroundStyle(iconForegroundColor)
                    .font(.system(size: 19, weight: .bold))
            }
            
            // Item Details
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(item.name)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    
                    // Storage location pill
                    HStack(spacing: 3) {
                        Image(systemName: item.storageLocation.icon)
                            .font(.system(size: 8))
                        Text(item.storageLocation.rawValue)
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.white.opacity(0.08), in: Capsule())
                    .foregroundStyle(Color.white.opacity(0.65))
                    
                    if item.isLowStock {
                        Text("LOW")
                            .font(.system(size: 8, weight: .black, design: .rounded))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(Color(hex: "#FF8C00"), in: Capsule())
                    }
                }
                
                HStack(spacing: 6) {
                    Text("\(formatQty(item.currentQuantity)) \(item.unit) left")
                        .font(.system(size: 12, weight: .semibold, design: .monospaced))
                        .foregroundStyle(item.isLowStock ? Color(hex: "#FF8C00") : Color(hex: "#73F233"))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                    
                    if let expiryText = item.expiryStatusText {
                        Text("• \(expiryText)")
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(item.isExpired ? Color.red : (item.isAboutToExpire ? Color.yellow : Color.white.opacity(0.5)))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    } else if item.dailyUsage > 0 {
                        Text("• ~\(item.daysRemaining)d")
                            .font(.system(size: 11, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.45))
                            .lineLimit(1)
                    }
                    
                    if item.proteinPerServing > 0 {
                        Text("• \(Int(item.proteinPerServing))g P")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.cyan)
                            .lineLimit(1)
                    }
                }
            }
            
            Spacer()
            
            // Fast Use / Fast Restock Buttons
            HStack(spacing: 6) {
                // Consume 1 unit / dose
                Button {
                    let unitNorm = SupplyItem.normalizedUnit(item.unit)
                    let deduct = unitNorm == "kg" ? 0.2 : (unitNorm == "g" ? 100 : (unitNorm == "L" ? 0.25 : (unitNorm == "ml" ? 100 : 1.0)))
                    withAnimation(.spring(response: 0.3)) {
                        item.consume(amount: deduct)
                        if modelContext.safeSave(actionDescription: "updating pantry stock") {
                            HapticFeedbackManager.shared.lightImpact()
                        }
                    }
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 11, weight: .bold))
                        .padding(8)
                        .background(Color.white.opacity(0.08), in: Circle())
                        .foregroundStyle(.white)
                }
                .disabled(item.currentQuantity <= 0)
                
                // Restock button
                Button {
                    let unitNorm = SupplyItem.normalizedUnit(item.unit)
                    let refill: Double
                    if unitNorm == "kg" || unitNorm == "L" {
                        refill = 1.0
                    } else if unitNorm == "g" || unitNorm == "ml" {
                        refill = 500.0
                    } else if unitNorm == "eggs" {
                        refill = 6.0
                    } else {
                        refill = item.totalCapacity > 0 ? item.totalCapacity : 1.0
                    }
                    withAnimation(.spring(response: 0.3)) {
                        item.restock(amount: refill)
                        if modelContext.safeSave(actionDescription: "restocking pantry item") {
                            HapticFeedbackManager.shared.success()
                        }
                    }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 11, weight: .bold))
                        .padding(8)
                        .background(Color.cyan.opacity(0.2), in: Circle())
                        .foregroundStyle(Color.cyan)
                }
            }
        }
        .padding(12)
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(item.isLowStock ? Color(hex: "#FF8C00").opacity(0.35) : Color.white.opacity(0.06), lineWidth: 1)
        )
        .contextMenu {
            Button {
                item.restock(amount: item.totalCapacity > 0 ? item.totalCapacity : 1.0)
                _ = modelContext.safeSave(actionDescription: "restocking pantry item")
            } label: {
                Label("Full Restock", systemImage: "arrow.counterclockwise")
            }
            
            Button {
                item.isTickedInShoppingList.toggle()
                _ = modelContext.safeSave(actionDescription: "updating shopping list")
            } label: {
                Label(item.isTickedInShoppingList ? "Remove from Shopping List" : "Add to Shopping List", systemImage: "cart")
            }
            
            Button(role: .destructive) {
                withAnimation {
                    modelContext.delete(item)
                    _ = modelContext.safeSave(actionDescription: "deleting pantry item")
                }
            } label: {
                Label("Delete Item", systemImage: "trash")
            }
        }
    }
    
    private var iconBackgroundColor: Color {
        if item.isLowStock {
            return Color(hex: "#FF8C00").opacity(0.18)
        }
        switch item.storageLocation {
        case .fridge: return Color.cyan.opacity(0.15)
        case .freezer: return Color.blue.opacity(0.2)
        case .cupboard: return Color(hex: "#73F233").opacity(0.15)
        }
    }
    
    private var iconForegroundColor: Color {
        if item.isLowStock {
            return Color(hex: "#FF8C00")
        }
        switch item.storageLocation {
        case .fridge: return Color.cyan
        case .freezer: return Color(hex: "#64B5F6")
        case .cupboard: return Color(hex: "#73F233")
        }
    }
    
    private func formatQty(_ val: Double) -> String {
        SupplyItem.formatQuantity(val)
    }
}

public typealias SupplyRowView = PantryItemRowView
