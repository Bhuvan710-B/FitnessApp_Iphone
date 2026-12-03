import SwiftUI
import SwiftData

public struct MuscleDetailView: View {
    public let status: MuscleRecoveryStatus
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \WorkoutSession.date, order: .reverse) private var workoutSessions: [WorkoutSession]
    
    @State private var simulatedHours: Double = 0.0
    @State private var showingQuickLog: Bool = false
    
    public init(status: MuscleRecoveryStatus) {
        self.status = status
    }
    
    private var projectedRecoveryPercentage: Double {
        let current = status.recoveryPercentage
        guard current < 1.0 else { return 1.0 }
        let additional = simulatedHours / Double(max(1, status.muscle.recommendedRecoveryHours))
        return min(1.0, current + additional)
    }
    
    // Sessions that included this muscle
    private var targetedSessions: [WorkoutSession] {
        workoutSessions.filter { session in
            session.exercises.contains(where: { $0.primaryMuscle == status.muscle })
        }
    }
    
    // Weekly volume (sets completed in last 7 days)
    private var weeklySetsCompleted: Int {
        let calendar = Calendar.current
        guard let sevenDaysAgo = calendar.date(byAdding: .day, value: -7, to: Date()) else { return 0 }
        let recent = targetedSessions.filter { $0.date >= sevenDaysAgo }
        var totalSets = 0
        for s in recent {
            let exercisesForMuscle = s.exercises.filter { $0.primaryMuscle == status.muscle }
            for ex in exercisesForMuscle {
                totalSets += ex.sets.count
            }
        }
        return totalSets
    }
    
    // Recent sets performed for this muscle (Part 3)
    private struct MuscleLoggedSet: Identifiable {
        let id = UUID()
        let exerciseName: String
        let setNumber: Int
        let weightKg: Double
        let reps: Int
        let date: Date
    }
    
    private var recentLoggedSets: [MuscleLoggedSet] {
        var list: [MuscleLoggedSet] = []
        for session in targetedSessions {
            let exercises = session.exercises.filter { $0.primaryMuscle == status.muscle }
            for ex in exercises {
                for set in ex.sets where set.isCompleted {
                    list.append(MuscleLoggedSet(
                        exerciseName: ex.exerciseName,
                        setNumber: set.setNumber,
                        weightKg: set.weightKg,
                        reps: set.reps,
                        date: session.date
                    ))
                }
            }
        }
        return Array(list.prefix(8))
    }
    
    private var hoursUntilFullRecovery: Int {
        let remainingFraction = max(0.0, 1.0 - projectedRecoveryPercentage)
        return Int((remainingFraction * Double(status.muscle.recommendedRecoveryHours)).rounded())
    }
    
    private var recoveryTargetDate: Date {
        Date().addingTimeInterval(TimeInterval(hoursUntilFullRecovery * 3600))
    }
    
    private let recommendedWeeklySets: Int = 14 // Standard hypertrophy baseline
    
    private var recommendedSplit: String {
        switch status.muscle {
        case .back, .biceps:
            return "Pull Day"
        case .legs, .glutes:
            return "Leg Day"
        case .core:
            return "Full Body"
        case .chest, .shoulders, .triceps:
            return "Push Day"
        }
    }
    
    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header Hero
                HStack(alignment: .top, spacing: 16) {
                    ZStack {
                        Circle()
                            .fill(status.muscle.tintColor.opacity(0.15))
                            .frame(width: 64, height: 64)
                        Image(systemName: status.muscle.systemImage)
                            .font(.title)
                            .foregroundStyle(status.muscle.tintColor)
                    }
                    
                    VStack(alignment: .leading, spacing: 4) {
                        Text(status.muscle.rawValue)
                            .font(.title2.bold())
                        
                        HStack(spacing: 6) {
                            Circle()
                                .fill(status.isReadyToTrain ? Color.green : Color.orange)
                                .frame(width: 8, height: 8)
                            Text(status.isReadyToTrain ? "Ready to Train" : "Recovering (\(Int(status.recoveryPercentage * 100))%)")
                                .font(.caption.bold())
                                .foregroundStyle(status.isReadyToTrain ? Color.green : Color.orange)
                        }
                    }
                    Spacer()
                    
                    // Quick Action: Log workout for this muscle
                    Button {
                        showingQuickLog = true
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "plus")
                            Text("Log")
                        }
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(status.muscle.tintColor, in: Capsule())
                    }
                }
                .padding(20)
                .glassCard()
                
                // Weekly Volume & Hypertrophy Process Card
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text("Weekly Volume Progress")
                            .font(.headline)
                        Spacer()
                        Text("\(weeklySetsCompleted) / \(recommendedWeeklySets) sets")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(weeklySetsCompleted >= recommendedWeeklySets ? Color.green : status.muscle.tintColor)
                    }
                    
                    let progress = min(1.0, Double(weeklySetsCompleted) / Double(recommendedWeeklySets))
                    ProgressView(value: progress)
                        .tint(progress >= 1.0 ? Color.green : status.muscle.tintColor)
                    
                    HStack {
                        Text("Hypertrophy Target: 12–16 sets / week")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(progress >= 1.0 ? "Target Reached! 🏆" : "\(recommendedWeeklySets - weeklySetsCompleted) sets remaining")
                            .font(.caption2.bold())
                            .foregroundStyle(progress >= 1.0 ? Color.green : .white.opacity(0.7))
                    }
                }
                .padding(20)
                .glassCard()
                
                // Anatomy Overview
                VStack(alignment: .leading, spacing: 8) {
                    Text("Anatomy & Function")
                        .font(.headline)
                    Text(status.muscle.anatomicalDescription)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineSpacing(4)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(20)
                .glassCard()
                
                // Recovery Timeline Card with Interactive Projection Slider
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("Recovery Window")
                            .font(.headline)
                        Spacer()
                        Text("\(status.muscle.recommendedRecoveryHours) hrs standard")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    ProgressView(value: projectedRecoveryPercentage)
                        .tint(projectedRecoveryPercentage >= 0.85 ? Color.green : Color.orange)
                    
                    HStack {
                        Text(status.hoursSinceLastWorkout != nil ? "Last trained: \(Int(status.hoursSinceLastWorkout!))h ago" : "Fully primed")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(Int(projectedRecoveryPercentage * 100))% Capacity")
                            .font(.caption2.bold())
                            .foregroundStyle(projectedRecoveryPercentage >= 0.85 ? Color.green : Color.orange)
                    }
                    
                    // Interactive Hours Projection Slider
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Fast-Forward Time Projection:")
                                .font(.system(size: 11, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.7))
                            Spacer()
                            Text("+\(Int(simulatedHours)) hours")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(status.muscle.tintColor)
                        }
                        Slider(value: $simulatedHours, in: 0...48, step: 2)
                            .tint(status.muscle.tintColor)
                    }
                    .padding(.top, 4)
                    
                    if hoursUntilFullRecovery == 0 {
                        HStack(spacing: 6) {
                            Image(systemName: "checkmark.seal.fill")
                                .foregroundStyle(Color.green)
                            Text("100% Recovered • Ready for max load")
                                .font(.caption.bold())
                                .foregroundStyle(Color.green)
                        }
                        .padding(.top, 4)
                    } else {
                        HStack(spacing: 6) {
                            Image(systemName: "timer")
                                .foregroundStyle(Color.orange)
                            Text("Full recovery in ~\(hoursUntilFullRecovery) hrs (\(recoveryTargetDate.formatted(date: .abbreviated, time: .shortened)))")
                                .font(.caption.bold())
                                .foregroundStyle(Color.orange)
                        }
                        .padding(.top, 4)
                    }
                }
                .padding(20)
                .glassCard()
                
                // Recent Sets Completed (Part 3)
                if !recentLoggedSets.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Recent Sets Completed")
                                .font(.headline)
                            Spacer()
                            Text("\(recentLoggedSets.count) logged sets")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        
                        VStack(spacing: 8) {
                            ForEach(recentLoggedSets) { loggedSet in
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(loggedSet.exerciseName)
                                            .font(.system(size: 13, weight: .bold, design: .rounded))
                                            .foregroundStyle(.white)
                                        Text("Set \(loggedSet.setNumber) • \(loggedSet.date.formatted(date: .abbreviated, time: .shortened))")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                    
                                    Spacer()
                                    
                                    VStack(alignment: .trailing, spacing: 2) {
                                        Text("\(loggedSet.weightKg > 0 ? "\(Int(loggedSet.weightKg)) kg × " : "")\(loggedSet.reps) reps")
                                            .font(.system(size: 13, weight: .black, design: .monospaced))
                                            .foregroundStyle(status.muscle.tintColor)
                                        if loggedSet.weightKg > 0 {
                                            Text("\(Int(loggedSet.weightKg * Double(loggedSet.reps))) kg vol")
                                                .font(.system(size: 10, design: .monospaced))
                                                .foregroundStyle(Color.white.opacity(0.5))
                                        }
                                    }
                                }
                                .padding(10)
                                .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
                            }
                        }
                    }
                    .padding(20)
                    .glassCard()
                }
                
                // Recent Sessions Targeting this Muscle
                if !targetedSessions.isEmpty {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Recent Sessions Targeting \(status.muscle.rawValue)")
                            .font(.headline)
                        
                        ForEach(targetedSessions.prefix(3)) { session in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(session.name)
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                    Text(session.date.formatted(date: .abbreviated, time: .shortened))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                let exCount = session.exercises.filter { $0.primaryMuscle == status.muscle }.count
                                Text("\(exCount) exercise\(exCount == 1 ? "" : "s")")
                                    .font(.caption.bold())
                                    .foregroundStyle(status.muscle.tintColor)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(status.muscle.tintColor.opacity(0.12), in: Capsule())
                            }
                            .padding(12)
                            .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .padding(20)
                    .glassCard()
                }
                
                // Recommended Exercises
                VStack(alignment: .leading, spacing: 14) {
                    Text("Recommended Exercises")
                        .font(.headline)
                    
                    let exercises = ExerciseCatalog.exercises(for: status.muscle)
                    ForEach(exercises) { exercise in
                        exerciseRow(exercise)
                    }
                }
            }
            .padding(20)
        }
        .background(Color.black.ignoresSafeArea())
        .navigationTitle(status.muscle.rawValue)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("Done") {
                    dismiss()
                }
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            }
        }
        .sheet(isPresented: $showingQuickLog) {
            QuickLogWorkoutSheet(initialSplit: recommendedSplit)
        }
    }
    
    private func exerciseRow(_ exercise: ExerciseItem) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(exercise.name)
                        .font(.headline)
                    Text("\(exercise.equipment) • \(exercise.difficulty)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(exercise.defaultSets) sets × \(exercise.defaultReps)")
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(status.muscle.tintColor.opacity(0.12))
                    .foregroundStyle(status.muscle.tintColor)
                    .clipShape(Capsule())
            }
            
            Divider()
            
            // Key Form Cues
            VStack(alignment: .leading, spacing: 4) {
                Text("Form Tips:")
                    .font(.caption2.bold())
                    .foregroundStyle(.secondary)
                ForEach(exercise.formCues, id: \.self) { cue in
                    HStack(alignment: .top, spacing: 6) {
                        Text("•")
                            .foregroundStyle(status.muscle.tintColor)
                        Text(cue)
                            .font(.caption)
                            .foregroundStyle(.primary)
                    }
                }
            }
        }
        .padding(16)
        .glassCard()
    }
}
