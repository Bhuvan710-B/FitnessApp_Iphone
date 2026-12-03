import SwiftUI
import SwiftData

public struct SuppliesDashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \SupplyItem.name) private var supplies: [SupplyItem]
    @Query(sort: \WorkoutSession.date, order: .reverse) private var recentWorkouts: [WorkoutSession]
    
    @State private var showingAddSheet = false
    @State private var selectedCategory: SupplyCategory? = nil
    @State private var activeFilter: String = "All"
    
    public init() {}
    
    public var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(spacing: 20) {
                    // Header hero
                    headerCard
                    
                    // History-based workout analysis
                    smartCorrelationAnalysisCard
                    
                    // Filter pills
                    filterBar
                    
                    // Supplies grid
                    if filteredSupplies.isEmpty {
                        emptySuppliesState
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(filteredSupplies) { item in
                                SupplyRowView(item: item)
                            }
                        }
                    }
                }
                .padding(.horizontal, FitnessTheme.Spacing.screenMargin)
                .padding(.top, 16)
                .padding(.bottom, 120)
            }
            .navigationTitle("Supplies & Gear")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAddSheet = true
                    } label: {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(FitnessTheme.Colors.limeAccent)
                    }
                }
            }
            .sheet(isPresented: $showingAddSheet) {
                AddSupplySheet()
            }
        }
    }
    
    private var filteredSupplies: [SupplyItem] {
        if let cat = selectedCategory {
            return supplies.filter { $0.category == cat }
        }
        return supplies
    }
    
    private var headerCard: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(FitnessTheme.Colors.limeAccent.opacity(0.15))
                    .frame(width: 56, height: 56)
                
                Image(systemName: "cross.vial.fill")
                    .font(.system(size: 26))
                    .foregroundStyle(FitnessTheme.Colors.limeAccent)
                    .symbolEffect(.bounce, value: supplies.count)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("STASH & INVENTORY")
                    .font(FitnessTheme.Typography.caption)
                    .foregroundStyle(FitnessTheme.Colors.limeAccent)
                    .tracking(1.2)
                
                Text("\(supplies.filter { $0.isAvailable }.count) Active Items Available")
                    .font(FitnessTheme.Typography.title3)
                    .foregroundStyle(.white)
                
                let lowCount = supplies.filter { $0.isLowStock }.count
                if lowCount > 0 {
                    Text("\(lowCount) items low on supply")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(FitnessTheme.Colors.amberAccent)
                } else {
                    Text("All supplies adequately stocked")
                        .font(.system(size: 11))
                        .foregroundStyle(FitnessTheme.Colors.textSecondary)
                }
            }
            
            Spacer()
        }
        .padding(FitnessTheme.Spacing.cardPadding)
        .layeredGlass(accentColor: FitnessTheme.Colors.limeAccent)
    }
    
    // Analyses workout history against supplies
    private var smartCorrelationAnalysisCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("TRAINING & SUPPLY ANALYSIS", systemImage: "sparkles")
                    .font(FitnessTheme.Typography.caption)
                    .foregroundStyle(FitnessTheme.Colors.limeAccent)
                    .tracking(1.2)
                Spacer()
            }
            
            let recent = recentWorkouts.first
            let recentMuscle = recent?.exercises.first?.exerciseName ?? "Weight Training"
            
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 10) {
                    Image(systemName: "bolt.fill")
                        .foregroundStyle(FitnessTheme.Colors.limeAccent)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Post-Session Synergy")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                        
                        Text("Based on your recent session (\(recentMuscle)), your muscles need rapid glycogen replenishment and protein synthesis.")
                            .font(.system(size: 12))
                            .foregroundStyle(FitnessTheme.Colors.textSecondary)
                    }
                }
                
                Divider().background(Color.white.opacity(0.1))
                
                // Recommendations based on available stash
                if let protein = supplies.first(where: { $0.name.localizedCaseInsensitiveContains("protein") && $0.isAvailable }) {
                    recommendationPill(
                        item: protein,
                        recommendation: "Take 1 scoop (\(protein.unit)) now. ~\(protein.daysRemaining) days left in stash."
                    )
                }
                
                if let creatine = supplies.first(where: { $0.name.localizedCaseInsensitiveContains("creatine") && $0.isAvailable }) {
                    recommendationPill(
                        item: creatine,
                        recommendation: "5g daily maintenance. Keeps cellular ATP primed."
                    )
                }
            }
            .padding(12)
            .background(Color.white.opacity(0.04))
            .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .padding(FitnessTheme.Spacing.cardPadding)
        .layeredGlass(accentColor: FitnessTheme.Colors.limeAccent)
    }
    
    private func recommendationPill(item: SupplyItem, recommendation: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: item.category.icon)
                .font(.system(size: 12))
                .foregroundStyle(FitnessTheme.Colors.limeAccent)
            
            VStack(alignment: .leading, spacing: 1) {
                Text(item.name)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.white)
                Text(recommendation)
                    .font(.system(size: 11))
                    .foregroundStyle(FitnessTheme.Colors.textSecondary)
            }
            Spacer()
        }
    }
    
    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                filterChip(title: "All", isSelected: selectedCategory == nil) {
                    selectedCategory = nil
                }
                
                ForEach(SupplyCategory.allCases, id: \.self) { cat in
                    filterChip(title: cat.rawValue, isSelected: selectedCategory == cat) {
                        selectedCategory = cat
                    }
                }
            }
        }
    }
    
    private func filterChip(title: String, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: isSelected ? .bold : .medium))
                .foregroundStyle(isSelected ? .black : .white)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(
                    Capsule().fill(isSelected ? FitnessTheme.Colors.limeAccent : Color.white.opacity(0.08))
                )
        }
    }
    
    private var emptySuppliesState: some View {
        VStack(spacing: 12) {
            Image(systemName: "tray.fill")
                .font(.system(size: 40))
                .foregroundStyle(Color.gray.opacity(0.4))
            
            Text("No Supplies in this Category")
                .font(.headline)
                .foregroundStyle(.white)
            
            Text("Tap the '+' button at the top to log your supplements, shaker, resistance bands, or dumbbells.")
                .font(.caption)
                .foregroundStyle(FitnessTheme.Colors.textSecondary)
                .multilineTextAlignment(.center)
        }
        .padding(32)
    }
}
