import SwiftUI
import SwiftData

// MARK: - Ghost Race Bar View (Stage G2)
public struct GhostRaceBarView: View {
    public let exerciseName: String
    public let ghost: GhostSnapshot?
    public let comparison: GhostComparisonResult
    @Binding public var selectedKind: GhostKind
    public var onSeedSampleGhost: (() -> Void)? = nil
    
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var previousStatus: GhostComparisonStatus = .level
    @State private var showOvertakeBurst: Bool = false
    @State private var ghostBounce: CGFloat = 0.0
    
    public init(
        exerciseName: String,
        ghost: GhostSnapshot?,
        comparison: GhostComparisonResult,
        selectedKind: Binding<GhostKind>,
        onSeedSampleGhost: (() -> Void)? = nil
    ) {
        self.exerciseName = exerciseName
        self.ghost = ghost
        self.comparison = comparison
        self._selectedKind = selectedKind
        self.onSeedSampleGhost = onSeedSampleGhost
    }
    
    // Normalized track positions (0.0 to 1.0)
    private var ghostProgress: CGFloat {
        guard let ghost = ghost, !ghost.workingSets.isEmpty else { return 0.5 }
        let total = CGFloat(max(1, ghost.workingSets.count))
        let done = CGFloat(min(comparison.currentSetNumber - 1, ghost.workingSets.count))
        return min(0.92, max(0.08, done / total))
    }
    
    private var userProgress: CGFloat {
        guard let ghost = ghost, ghost.totalVolumeKg > 0 else { return 0.5 }
        let ratio = CGFloat(comparison.cumulativeUserVolume / ghost.totalVolumeKg)
        return min(0.92, max(0.08, ratio))
    }
    
    public var body: some View {
        VStack(spacing: Spacing.sm) {
            // Header Row: Ghost Badge, Exercise Status Chip, and Ghost Kind Selector
            HStack(alignment: .center) {
                HStack(spacing: 5) {
                    Image(systemName: "figure.run")
                        .font(.system(size: 11, weight: .black))
                        .foregroundStyle(Color.cyan)
                    Text("GHOST LIFT")
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .tracking(1.2)
                        .foregroundStyle(Color.cyan)
                }
                
                Spacer()
                
                // Live Status Chip
                statusBadge
            }
            
            // Ghost Kind Switcher (Rule G3: Last, Best, Avg of 3)
            VStack(alignment: .leading, spacing: 4) {
                Picker("Ghost Type", selection: $selectedKind) {
                    ForEach(GhostKind.allCases) { kind in
                        Text(kind.title).tag(kind)
                    }
                }
                .pickerStyle(.segmented)
                
                Text(selectedKind.shortDescription)
                    .font(.system(size: 10, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.55))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.top, 2)
            
            // The Live Racing Track
            if ghost == nil {
                // Rule G2: First time doing exercise - No Ghost
                noGhostSettingBaselineCard
            } else {
                // Active Race Track
                activeRaceTrack
            }
            
            // Dynamic Encouraging Copy (Rule G1: Never shame, Ember personality)
            HStack(spacing: 6) {
                Image(systemName: comparison.status == .ahead ? "sparkles" : (comparison.status == .behind ? "bolt.heart.fill" : "flame.fill"))
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(statusColor)
                
                Text(comparison.encouragingMessage)
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(2)
                
                Spacer()
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(statusColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 8))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(statusColor.opacity(0.3), lineWidth: 1))
        }
        .padding(Spacing.md)
        .layeredGlass(accent: statusColor, cornerRadius: CornerRadius.md)
        .onChange(of: comparison.status) { oldVal, newVal in
            guard !reduceMotion else { return }
            if oldVal == .behind && newVal == .ahead {
                // Overtake particle burst!
                showOvertakeBurst = true
                HapticFeedbackManager.shared.success()
            } else if oldVal == .ahead && newVal == .behind {
                // Ghost gentle bounce
                withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
                    ghostBounce = -8.0
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    withAnimation { ghostBounce = 0.0 }
                }
                HapticFeedbackManager.shared.lightImpact()
            }
            previousStatus = newVal
        }
    }
    
    // MARK: - Status Badge
    private var statusBadge: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(statusColor)
                .frame(width: 6, height: 6)
            
            Text(statusBadgeText)
                .font(.system(size: 10, weight: .black, design: .rounded))
                .foregroundStyle(statusColor)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(statusColor.opacity(0.15), in: Capsule())
    }
    
    private var statusBadgeText: String {
        switch comparison.status {
        case .ahead:
            let vol = Int(comparison.cumulativeVolumeDelta)
            return vol > 0 ? "+\(vol) kg Ahead" : "Ahead"
        case .level:
            return "Neck & Neck"
        case .behind:
            let vol = Int(abs(comparison.cumulativeVolumeDelta))
            return vol > 0 ? "Ghost +\(vol) kg" : "Chasing Ghost"
        case .none:
            return "Setting Baseline"
        }
    }
    
    private var statusColor: Color {
        switch comparison.status {
        case .ahead: return Color(red: 1.0, green: 0.45, blue: 0.15) // Ember vibrant orange
        case .level: return Color.yellow
        case .behind: return Color.cyan // Ghost icy glow
        case .none: return Color(red: 0.6, green: 0.4, blue: 0.9)
        }
    }
    
    // MARK: - Active Race Track
    private var activeRaceTrack: some View {
        VStack(spacing: 6) {
            GeometryReader { geo in
                let trackWidth = geo.size.width
                let trackHeight: CGFloat = 44
                
                ZStack(alignment: .leading) {
                    // Track Rail Background
                    RoundedRectangle(cornerRadius: 14)
                        .fill(Color.white.opacity(0.06))
                        .frame(height: trackHeight)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(Color.white.opacity(0.1), lineWidth: 1)
                        )
                    
                    // Track Center Guide Line & Finish Line
                    HStack {
                        Text("START")
                            .font(.system(size: 8, weight: .black, design: .monospaced))
                            .foregroundStyle(Color.white.opacity(0.3))
                            .padding(.leading, 8)
                        Spacer()
                        Rectangle()
                            .fill(Color.white.opacity(0.15))
                            .frame(width: 1, height: 24)
                        Spacer()
                        Text("FINISH")
                            .font(.system(size: 8, weight: .black, design: .monospaced))
                            .foregroundStyle(Color.white.opacity(0.3))
                            .padding(.trailing, 8)
                    }
                    
                    // Ghost Ember (Translucent blue past self)
                    let ghostX = trackWidth * ghostProgress - 16
                    GhostEmberView(size: 28, isAhead: comparison.status == .behind)
                        .offset(x: max(6, min(trackWidth - 34, ghostX)), y: ghostBounce)
                        .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.7), value: ghostProgress)
                    
                    // User Ember (Fiery current self)
                    let userX = trackWidth * userProgress - 16
                    WorkoutEmberAvatarView(size: 30, isAhead: comparison.status == .ahead)
                        .offset(x: max(6, min(trackWidth - 36, userX)))
                        .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.7), value: userProgress)
                }
            }
            .frame(height: 44)
            
            // Volume Metric Sub-Row
            HStack {
                HStack(spacing: 3) {
                    Text("You:")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.orange)
                    Text("\(Int(comparison.cumulativeUserVolume)) kg")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                }
                
                Spacer()
                
                Text(comparison.ghostSetSummary)
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(Color.white.opacity(0.6))
                
                Spacer()
                
                HStack(spacing: 3) {
                    Text("Ghost:")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.cyan)
                    Text("\(Int(comparison.cumulativeGhostVolume)) kg")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                }
            }
            .padding(.horizontal, 4)
        }
    }
    
    // MARK: - No Ghost Setting Baseline Card (Rule G2)
    private var noGhostSettingBaselineCard: some View {
        HStack(spacing: 12) {
            GhostEmberView(size: 34, isAhead: false, isPulseGlowing: true)
            
            VStack(alignment: .leading, spacing: 3) {
                Text("Setting Your Ghost Baseline")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text("This is your first session recording \(exerciseName). Ghost Ember will record these sets as your future racing baseline.")
                    .font(.system(size: 10, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.7))
                    .lineLimit(2)
            }
            
            Spacer()
            
            if let seedAction = onSeedSampleGhost {
                Button {
                    seedAction()
                } label: {
                    VStack(spacing: 2) {
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 11, weight: .black))
                        Text("Load Ghost")
                            .font(.system(size: 9, weight: .black, design: .rounded))
                    }
                    .foregroundStyle(.black)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 6)
                    .background(Color.cyan, in: RoundedRectangle(cornerRadius: 8))
                }
            }
        }
        .padding(10)
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
    }
}

// MARK: - Stage G2 SwiftUI Previews
#Preview("Ghost Lift - 5 Race States") {
    let mockGhost3Sets = GhostSnapshot(
        exerciseId: "bench_press",
        exerciseName: "Barbell Bench Press",
        kind: .last,
        sets: [
            GhostSet(setNumber: 1, weightKg: 80, reps: 5, restSeconds: 90),
            GhostSet(setNumber: 2, weightKg: 80, reps: 5, restSeconds: 90),
            GhostSet(setNumber: 3, weightKg: 80, reps: 5, restSeconds: 90)
        ]
    )
    
    let mockGhost4Sets = GhostSnapshot(
        exerciseId: "bench_press",
        exerciseName: "Barbell Bench Press",
        kind: .last,
        sets: [
            GhostSet(setNumber: 1, weightKg: 80, reps: 6, restSeconds: 90),
            GhostSet(setNumber: 2, weightKg: 80, reps: 6, restSeconds: 90),
            GhostSet(setNumber: 3, weightKg: 80, reps: 6, restSeconds: 90),
            GhostSet(setNumber: 4, weightKg: 80, reps: 6, restSeconds: 90)
        ]
    )
    
    ScrollView {
        VStack(spacing: 20) {
            // 1. No ghost (Rule G2)
            VStack(alignment: .leading, spacing: 6) {
                Text("1. NO GHOST (SETTING BASELINE)")
                    .font(.caption.bold())
                    .foregroundStyle(.gray)
                GhostRaceBarView(
                    exerciseName: "Barbell Bench Press",
                    ghost: nil,
                    comparison: GhostEngine.shared.compare(currentSets: [], ghost: nil),
                    selectedKind: .constant(.last)
                )
            }
            
            // 2. Ahead
            VStack(alignment: .leading, spacing: 6) {
                Text("2. AHEAD (+240 KG)")
                    .font(.caption.bold())
                    .foregroundStyle(.gray)
                let setsAhead = [
                    SetRecord(setNumber: 1, weightKg: 80, reps: 6, isCompleted: true),
                    SetRecord(setNumber: 2, weightKg: 80, reps: 6, isCompleted: true),
                    SetRecord(setNumber: 3, weightKg: 80, reps: 6, isCompleted: true)
                ]
                GhostRaceBarView(
                    exerciseName: "Barbell Bench Press",
                    ghost: mockGhost3Sets,
                    comparison: GhostEngine.shared.compare(currentSets: setsAhead, ghost: mockGhost3Sets),
                    selectedKind: .constant(.last)
                )
            }
            
            // 3. Level
            VStack(alignment: .leading, spacing: 6) {
                Text("3. LEVEL (DEAD TIE)")
                    .font(.caption.bold())
                    .foregroundStyle(.gray)
                let setsLevel = [
                    SetRecord(setNumber: 1, weightKg: 80, reps: 5, isCompleted: true),
                    SetRecord(setNumber: 2, weightKg: 80, reps: 5, isCompleted: true),
                    SetRecord(setNumber: 3, weightKg: 80, reps: 5, isCompleted: true)
                ]
                GhostRaceBarView(
                    exerciseName: "Barbell Bench Press",
                    ghost: mockGhost3Sets,
                    comparison: GhostEngine.shared.compare(currentSets: setsLevel, ghost: mockGhost3Sets),
                    selectedKind: .constant(.last)
                )
            }
            
            // 4. Behind
            VStack(alignment: .leading, spacing: 6) {
                Text("4. BEHIND (ENCOURAGING COPY, NO SHAME)")
                    .font(.caption.bold())
                    .foregroundStyle(.gray)
                let setsBehind = [
                    SetRecord(setNumber: 1, weightKg: 80, reps: 4, isCompleted: true),
                    SetRecord(setNumber: 2, weightKg: 80, reps: 4, isCompleted: true),
                    SetRecord(setNumber: 3, weightKg: 80, reps: 4, isCompleted: true)
                ]
                GhostRaceBarView(
                    exerciseName: "Barbell Bench Press",
                    ghost: mockGhost3Sets,
                    comparison: GhostEngine.shared.compare(currentSets: setsBehind, ghost: mockGhost3Sets),
                    selectedKind: .constant(.last)
                )
            }
            
            // 5. Ghost has more sets
            VStack(alignment: .leading, spacing: 6) {
                Text("5. GHOST HAS MORE SETS (4 vs 2)")
                    .font(.caption.bold())
                    .foregroundStyle(.gray)
                let setsFewer = [
                    SetRecord(setNumber: 1, weightKg: 80, reps: 6, isCompleted: true),
                    SetRecord(setNumber: 2, weightKg: 80, reps: 6, isCompleted: true)
                ]
                GhostRaceBarView(
                    exerciseName: "Barbell Bench Press",
                    ghost: mockGhost4Sets,
                    comparison: GhostEngine.shared.compare(currentSets: setsFewer, ghost: mockGhost4Sets),
                    selectedKind: .constant(.last)
                )
            }
        }
        .padding()
    }
    .background(Color.black)
    .preferredColorScheme(.dark)
}
