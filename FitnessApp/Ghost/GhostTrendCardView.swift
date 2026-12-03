import SwiftUI

public struct GhostTrendCardView: View {
    @State private var showingExerciseManager: Bool = false
    @State private var records: [GhostRaceRecord] = []
    
    public init() {}
    
    private var winRate: Int {
        GhostEngine.shared.winRatePercentage
    }
    
    private var trendText: String {
        GhostEngine.shared.winTrendSummary
    }
    
    private var totalVolumeDelta: Double {
        records.reduce(0.0) { $0 + $1.volumeDeltaKg }
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "figure.run")
                        .font(.system(size: 13, weight: .black))
                        .foregroundStyle(Color.cyan)
                    Text("GHOST LIFT TREND")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .tracking(1.2)
                        .foregroundStyle(Color.cyan)
                }
                
                Spacer()
                
                Button {
                    showingExerciseManager = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "slider.horizontal.3")
                            .font(.system(size: 10, weight: .bold))
                        Text("Choose Exercises")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(.white.opacity(0.8))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.08), in: Capsule())
                }
            }
            
            // Win rate & headline
            HStack(alignment: .center, spacing: 14) {
                ZStack {
                    Circle()
                        .stroke(Color.white.opacity(0.1), lineWidth: 5)
                        .frame(width: 54, height: 54)
                    Circle()
                        .trim(from: 0, to: CGFloat(max(0.05, Double(winRate) / 100.0)))
                        .stroke(
                            LinearGradient(colors: [Color.cyan, Color(red: 0.13, green: 0.77, blue: 0.37)], startPoint: .topLeading, endPoint: .bottomTrailing),
                            style: StrokeStyle(lineWidth: 5, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .frame(width: 54, height: 54)
                    
                    Text("\(winRate)%")
                        .font(.system(size: 14, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                }
                
                VStack(alignment: .leading, spacing: 3) {
                    Text(trendText)
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                    
                    Text(totalVolumeDelta >= 0 ? "+\(Int(totalVolumeDelta)) kg total volume ahead of past self" : "\(Int(abs(totalVolumeDelta))) kg to catch up")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.6))
                }
            }
            
            // Recent Race History Dots (Last 8)
            if !records.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("RECENT RACES")
                        .font(.system(size: 9, weight: .bold, design: .rounded))
                        .tracking(1.0)
                        .foregroundStyle(Color.white.opacity(0.45))
                    
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(records.suffix(8).reversed()) { record in
                                HStack(spacing: 5) {
                                    Image(systemName: record.didBeatGhost ? "checkmark.circle.fill" : "arrow.up.right.circle.fill")
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(record.didBeatGhost ? Color(red: 0.13, green: 0.77, blue: 0.37) : Color.orange)
                                    Text(record.exerciseName)
                                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                    Text(record.volumeDeltaKg >= 0 ? "+\(Int(record.volumeDeltaKg))kg" : "\(Int(record.volumeDeltaKg))kg")
                                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                                        .foregroundStyle(record.didBeatGhost ? Color.green : Color.orange.opacity(0.8))
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(Color.white.opacity(0.04), in: Capsule())
                                .overlay(Capsule().stroke(Color.white.opacity(0.08), lineWidth: 1))
                            }
                        }
                    }
                }
                .padding(.top, 2)
            }
        }
        .padding(14)
        .background(Color(red: 0.08, green: 0.10, blue: 0.14), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.cyan.opacity(0.25), lineWidth: 1))
        .onAppear {
            refresh()
        }
        .sheet(isPresented: $showingExerciseManager) {
            GhostExerciseManagerSheet {
                refresh()
            }
        }
    }
    
    private func refresh() {
        let loaded = GhostEngine.shared.loadRaceHistory()
        if loaded.isEmpty {
            // Seed a few illustrative sample races if completely fresh for user discovery
            let seed = [
                GhostRaceRecord(exerciseName: "Barbell Bench Press", didBeatGhost: true, volumeDeltaKg: 120, beatenSetsCount: 3, totalSetsCount: 3),
                GhostRaceRecord(exerciseName: "Incline Dumbbell Press", didBeatGhost: true, volumeDeltaKg: 60, beatenSetsCount: 2, totalSetsCount: 3),
                GhostRaceRecord(exerciseName: "Barbell Squat", didBeatGhost: false, volumeDeltaKg: -40, beatenSetsCount: 1, totalSetsCount: 3),
                GhostRaceRecord(exerciseName: "Romanian Deadlift", didBeatGhost: true, volumeDeltaKg: 150, beatenSetsCount: 3, totalSetsCount: 3)
            ]
            records = seed
        } else {
            records = loaded
        }
    }
}

// MARK: - Ghost Exercise Manager Sheet
public struct GhostExerciseManagerSheet: View {
    @Environment(\.dismiss) private var dismiss
    public var onDismiss: () -> Void
    
    // Core catalog exercises
    private let commonExercises: [String] = [
        "Barbell Bench Press",
        "Incline Dumbbell Press",
        "Barbell Squat",
        "Romanian Deadlift",
        "Lat Pulldown",
        "Seated Cable Row",
        "Overhead Press",
        "Bicep Barbell Curl",
        "Tricep Rope Pushdown",
        "Leg Press"
    ]
    
    @State private var enabledStatus: [String: Bool] = [:]
    
    public init(onDismiss: @escaping () -> Void = {}) {
        self.onDismiss = onDismiss
    }
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Select which exercises you want to actively race against your past ghost. Disabled exercises won't show the Ghost race bar during workouts.")
                            .font(.system(size: 13, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.7))
                            .padding(.horizontal, 16)
                            .padding(.top, 8)
                        
                        VStack(spacing: 8) {
                            ForEach(commonExercises, id: \.self) { ex in
                                let isEnabled = enabledStatus[ex] ?? true
                                Button {
                                    let newVal = !isEnabled
                                    enabledStatus[ex] = newVal
                                    GhostEngine.shared.setGhostRaceEnabled(newVal, for: ex)
                                    HapticFeedbackManager.shared.selection()
                                } label: {
                                    HStack {
                                        Image(systemName: isEnabled ? "checkmark.circle.fill" : "circle")
                                            .font(.system(size: 18, weight: .bold))
                                            .foregroundStyle(isEnabled ? Color.cyan : Color.white.opacity(0.3))
                                        
                                        Text(ex)
                                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                                            .foregroundStyle(isEnabled ? .white : Color.white.opacity(0.4))
                                        
                                        Spacer()
                                        
                                        Text(isEnabled ? "Racing" : "Off")
                                            .font(.system(size: 11, weight: .bold, design: .rounded))
                                            .foregroundStyle(isEnabled ? Color.cyan : Color.white.opacity(0.3))
                                    }
                                    .padding(14)
                                    .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 12))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 16)
                    }
                    .padding(.bottom, 24)
                }
            }
            .navigationTitle("Exercises to Race")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        onDismiss()
                        dismiss()
                    }
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.cyan)
                }
            }
            .onAppear {
                for ex in commonExercises {
                    enabledStatus[ex] = GhostEngine.shared.isGhostRaceEnabled(for: ex)
                }
            }
        }
    }
}
