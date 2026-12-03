import SwiftUI
import SwiftData

public struct MuscleExplorerView: View {
    @Query private var workoutSessions: [WorkoutSession]
    @State private var selectedMuscleDetail: MuscleRecoveryStatus? = nil
    @State private var activeSplitFilter: String = "All"
    @State private var showingQuickLog: Bool = false
    
    public init() {}
    
    private var recoveryStatuses: [MuscleRecoveryStatus] {
        MuscleRecommendationEngine.evaluateAll(sessions: workoutSessions)
    }
    
    private var filteredStatuses: [MuscleRecoveryStatus] {
        switch activeSplitFilter {
        case "Push Day":
            let pushMuscles: [MuscleGroup] = [.chest, .shoulders, .triceps]
            return recoveryStatuses.filter { status in pushMuscles.contains(where: { $0 == status.muscle }) }
        case "Pull Day":
            let pullMuscles: [MuscleGroup] = [.back, .biceps]
            return recoveryStatuses.filter { status in pullMuscles.contains(where: { $0 == status.muscle }) }
        case "Legs & Core":
            let legMuscles: [MuscleGroup] = [.legs, .glutes, .core]
            return recoveryStatuses.filter { status in legMuscles.contains(where: { $0 == status.muscle }) }
        default:
            return recoveryStatuses
        }
    }
    
    public var body: some View {
        VStack(spacing: Spacing.lg) {
            // 3D Flippable Interactive Body Map
            BodyMapView(statuses: recoveryStatuses) { tappedMuscle in
                if let status = recoveryStatuses.first(where: { $0.muscle == tappedMuscle }) {
                    selectedMuscleDetail = status
                }
            }
            
            // Interactive Training Splits Section
            splitSection
            
            // Muscle Cards Directory (Filtered by split or all)
            muscleCardsGrid
        }
        .sheet(item: $selectedMuscleDetail) { status in
            NavigationStack {
                MuscleDetailView(status: status)
            }
        }
        .sheet(isPresented: $showingQuickLog) {
            QuickLogWorkoutSheet()
        }
    }
    
    // MARK: - Interactive Split Pills
    private var splitSection: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack {
                Text("TRAINING SPLITS")
                    .font(FitnessTheme.Typography.caption)
                    .foregroundStyle(SectionTheme.muscles.accentColor)
                    .tracking(1.2)
                Spacer()
                if activeSplitFilter != "All" {
                    Button("Show All") {
                        withAnimation(.spring()) {
                            activeSplitFilter = "All"
                        }
                    }
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.6))
                }
            }
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: Spacing.sm) {
                    splitButton(
                        title: "Push Day",
                        muscles: "Chest, Delts & Triceps",
                        icon: "arrow.up.right.circle.fill",
                        tint: .orange,
                        isSelected: activeSplitFilter == "Push Day"
                    )
                    
                    splitButton(
                        title: "Pull Day",
                        muscles: "Back, Biceps & Lats",
                        icon: "arrow.down.left.circle.fill",
                        tint: .blue,
                        isSelected: activeSplitFilter == "Pull Day"
                    )
                    
                    splitButton(
                        title: "Legs & Core",
                        muscles: "Quads, Hamstrings & Abs",
                        icon: "figure.run.circle.fill",
                        tint: .green,
                        isSelected: activeSplitFilter == "Legs & Core"
                    )
                }
            }
        }
    }
    
    private func splitButton(title: String, muscles: String, icon: String, tint: Color, isSelected: Bool) -> some View {
        Button {
            withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                if activeSplitFilter == title {
                    activeSplitFilter = "All"
                } else {
                    activeSplitFilter = title
                }
            }
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Image(systemName: icon)
                        .foregroundStyle(isSelected ? .white : tint)
                    Text(title)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Spacer()
                    if isSelected {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }
                Text(muscles)
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.6))
            }
            .padding(Spacing.md)
            .frame(width: 175)
            .background(
                RoundedRectangle(cornerRadius: CornerRadius.md)
                    .fill(isSelected ? tint.opacity(0.35) : Color.white.opacity(0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: CornerRadius.md)
                    .stroke(isSelected ? tint : Color.white.opacity(0.1), lineWidth: isSelected ? 1.5 : 1)
            )
        }
    }
    
    // MARK: - Muscle Cards Grid
    private var muscleCardsGrid: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack {
                Text(activeSplitFilter == "All" ? "All Muscle Groups (\(filteredStatuses.count))" : "\(activeSplitFilter) Muscles (\(filteredStatuses.count))")
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                
                Spacer()
                
                Button {
                    showingQuickLog = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                        Text("Log Workout")
                    }
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(SectionTheme.muscles.accentColor)
                }
            }
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: Spacing.sm) {
                ForEach(filteredStatuses) { status in
                    Button {
                        selectedMuscleDetail = status
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Image(systemName: status.muscle.systemImage)
                                    .foregroundStyle(status.muscle.tintColor)
                                Spacer()
                                Circle()
                                    .fill(status.isReadyToTrain ? Color.green : Color.orange)
                                    .frame(width: 8, height: 8)
                            }
                            Text(status.muscle.rawValue)
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text(status.isReadyToTrain ? "Ready to train" : "\(Int(status.recoveryPercentage * 100))% recovered")
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(status.isReadyToTrain ? Color.green : Color.orange)
                        }
                        .padding(Spacing.md)
                        .layeredGlass(accent: status.muscle.tintColor, cornerRadius: CornerRadius.md)
                    }
                }
            }
        }
    }
}
