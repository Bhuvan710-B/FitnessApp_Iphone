import SwiftUI
import SwiftData

public struct WorkoutListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WorkoutSession.date, order: .reverse) private var workoutSessions: [WorkoutSession]
    
    @State private var showingQuickLog: Bool = false
    @State private var quickLogTargetDate: Date = Date()
    @State private var showingStartLivePicker: Bool = false
    @State private var activeLiveSession: WorkoutSession? = nil
    @State private var selectedSessionForEdit: WorkoutSession? = nil
    @AppStorage("selectedWorkoutSegment") private var selectedSegment: Int = 0 // 0 = Sessions, 1 = Muscles & Recovery
    
    public init() {}
    
    private var completedSessions: [WorkoutSession] {
        workoutSessions.filter { $0.isCompleted }
    }
    
    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    // Segment Switcher (Sessions vs Muscle Recovery)
                    segmentSwitcher
                    
                    if selectedSegment == 0 {
                        // Ghost Lift Win Rate & Trend Card (Part 3)
                        GhostTrendCardView()
                        
                        // Live Workout & Post-Workout Action CTAs
                        workoutActionCards
                        
                        // Interactive Consistency Heat Map
                        WeeklyConsistencyHeatMap(sessions: workoutSessions) { date in
                            quickLogTargetDate = date
                            showingQuickLog = true
                        }
                        
                        // Swift Charts Weekly Progression Card
                        WeeklyComparisonChartView()
                        
                        // Workout History Cards
                        historySection
                    } else {
                        // Integrated Muscle Recovery & Splits
                        MuscleExplorerView()
                    }
                }
                .padding(.horizontal, Spacing.md)
                .padding(.top, Spacing.xs)
                .padding(.bottom, 96)
            }
            .scrollIndicators(.hidden)
            .navigationTitle(selectedSegment == 0 ? "Workouts" : "Muscles & Splits")
            .sheet(isPresented: $showingQuickLog) {
                QuickLogWorkoutSheet(targetDate: quickLogTargetDate)
            }
            .sheet(isPresented: $showingStartLivePicker) {
                StartLiveWorkoutSheet { exerciseName, muscle, weight, reps, sets in
                    startLiveWorkout(exerciseName: exerciseName, muscle: muscle, weight: weight, reps: reps, sets: sets)
                }
            }
            .fullScreenCover(item: $activeLiveSession) { session in
                ActiveWorkoutView(session: session)
            }
            .sheet(item: $selectedSessionForEdit) { session in
                WorkoutDetailEditSheet(session: session)
            }
            .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("OpenStartLiveWorkoutSheet"))) { _ in
                showingStartLivePicker = true
            }
            .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("OpenDirectActiveWorkout"))) { notif in
                let exerciseName = notif.userInfo?["exerciseName"] as? String ?? "Barbell Bench Press"
                let muscleStr = notif.userInfo?["muscle"] as? String ?? "Chest"
                let muscle = MuscleGroup(rawValue: muscleStr) ?? .chest
                let weight = notif.userInfo?["weight"] as? Double ?? 80.0
                let reps = notif.userInfo?["reps"] as? Int ?? 6
                let sets = notif.userInfo?["sets"] as? Int ?? 3
                startLiveWorkout(exerciseName: exerciseName, muscle: muscle, weight: weight, reps: reps, sets: sets)
            }
            .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("ReopenRestoredWorkoutSession"))) { notif in
                if let restored = notif.object as? WorkoutSession {
                    activeLiveSession = restored
                    if let firstEx = restored.exercises.sorted(by: { $0.orderIndex < $1.orderIndex }).first {
                        let sortedSets = firstEx.sets.sorted { $0.setNumber < $1.setNumber }
                        let activeSet = sortedSets.first(where: { !$0.isCompleted }) ?? sortedSets.last
                        ActivityCoordinator.shared.startWorkout(
                            exerciseName: firstEx.exerciseName,
                            currentSet: activeSet?.setNumber ?? 1,
                            totalSets: max(1, sortedSets.count),
                            weightKg: activeSet?.weightKg ?? 20.0,
                            reps: activeSet?.reps ?? 10
                        )
                    }
                }
            }
            .onAppear {
                if ProcessInfo.processInfo.arguments.contains("-testEditPastWorkout") {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        if let first = completedSessions.first {
                            selectedSessionForEdit = first
                        }
                    }
                }
            }
        }
    }
    
    private var workoutActionCards: some View {
        VStack(spacing: Spacing.sm) {
            // 1. Primary Live Workout CTA (Starts Dynamic Island activity after selecting exercise)
            Button {
                showingStartLivePicker = true
            } label: {
                HStack(spacing: Spacing.md) {
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.2))
                            .frame(width: 44, height: 44)
                        Image(systemName: "play.circle.fill")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(.white)
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("START LIVE WORKOUT")
                            .font(.system(size: 15, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                        Text("Real-time sets, weights & rest countdown")
                            .font(.system(size: 11, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.85))
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.white.opacity(0.8))
                }
                .padding(Spacing.md)
                .background(
                    LinearGradient(
                        colors: [SectionTheme.workouts.accentColor, SectionTheme.workouts.secondaryColor],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    in: RoundedRectangle(cornerRadius: CornerRadius.lg)
                )
                .shadow(color: SectionTheme.workouts.accentColor.opacity(0.4), radius: 14, x: 0, y: 6)
            }
            
            // 2. Post-Workout Freeform Entry (For users logging after their workout)
            Button {
                showingQuickLog = true
            } label: {
                HStack(spacing: Spacing.sm) {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(SectionTheme.workouts.accentColor)
                    
                    Text("Or Log Completed Session After Gym")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Color.white.opacity(0.4))
                }
                .padding(.horizontal, Spacing.md)
                .padding(.vertical, 12)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: CornerRadius.md))
                .overlay(RoundedRectangle(cornerRadius: CornerRadius.md).stroke(Color.white.opacity(0.08), lineWidth: 1))
            }
        }
    }
    
    private func startLiveWorkout(exerciseName: String, muscle: MuscleGroup, weight: Double, reps: Int, sets: Int) {
        let safeSets = min(30, max(1, sets))
        let safeWeight = min(1000.0, max(0.0, weight))
        let safeReps = min(500, max(1, reps))
        
        let session = WorkoutSession(name: "\(muscle.rawValue) Workout", date: Date(), notes: "Tracked live")
        let log = ExerciseLog(
            exerciseName: exerciseName,
            primaryMuscle: muscle,
            orderIndex: 0
        )
        for i in 1...safeSets {
            let set = SetRecord(setNumber: i, weightKg: safeWeight, reps: safeReps)
            log.sets.append(set)
        }
        session.exercises.append(log)
        modelContext.insert(session)
        guard modelContext.safeSave(actionDescription: "starting live workout") else { return }
        
        activeLiveSession = session
        ActivityCoordinator.shared.startWorkout(
            exerciseName: exerciseName,
            currentSet: 1,
            totalSets: safeSets,
            weightKg: safeWeight,
            reps: safeReps
        )
    }
    
    private var segmentSwitcher: some View {
        HStack(spacing: 6) {
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                    selectedSegment = 0
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "flame.fill")
                    Text("Sessions")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                }
                .foregroundStyle(selectedSegment == 0 ? .black : .white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(
                    Capsule().fill(selectedSegment == 0 ? SectionTheme.workouts.accentColor : Color.white.opacity(0.06))
                )
            }
            
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                    selectedSegment = 1
                }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "figure.strengthtraining.traditional")
                    Text("Muscles & Recovery")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                }
                .foregroundStyle(selectedSegment == 1 ? .black : .white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(
                    Capsule().fill(selectedSegment == 1 ? SectionTheme.workouts.accentColor : Color.white.opacity(0.06))
                )
            }
        }
        .padding(4)
        .background(Capsule().fill(Color.white.opacity(0.05)))
    }
    

    
    private var historySection: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("Recent Logged Sessions")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            
            if completedSessions.isEmpty {
                VStack(spacing: Spacing.xs) {
                    Text("No Completed Sessions Yet")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Tap 'Log Completed Workout' above to record your session.")
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.6))
                }
                .frame(maxWidth: .infinity)
                .padding(Spacing.xl)
                .layeredGlass(accent: SectionTheme.workouts.accentColor)
            } else {
                ForEach(completedSessions) { session in
                    sessionHistoryRow(session)
                }
            }
        }
    }
    
    private func sessionHistoryRow(_ session: WorkoutSession) -> some View {
        let sortedExercises = session.exercises.sorted { $0.orderIndex < $1.orderIndex }
        return VStack(alignment: .leading, spacing: Spacing.sm) {
            Button {
                selectedSessionForEdit = session
                HapticFeedbackManager.shared.lightImpact()
            } label: {
                VStack(alignment: .leading, spacing: Spacing.sm) {
                    // Header: Name & Date
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(session.name)
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text(session.date.formatted(date: .abbreviated, time: .shortened))
                                .font(.system(size: 11, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.5))
                        }
                        Spacer()
                        
                        // Duration Badge
                        let mins = max(15, session.durationSeconds / 60)
                        HStack(spacing: 4) {
                            Image(systemName: "clock")
                                .font(.system(size: 10))
                            Text("\(mins) min")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(Color.white.opacity(0.7))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.08), in: Capsule())
                    }
                    
                    // Muscle Tags with Theme Colors
                    let muscles = Array(Set(sortedExercises.map { $0.primaryMuscle }))
                    if !muscles.isEmpty {
                        HStack(spacing: 6) {
                            ForEach(muscles, id: \.self) { muscle in
                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(muscle.tintColor)
                                        .frame(width: 6, height: 6)
                                    Text(muscle.rawValue)
                                        .font(.system(size: 10, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                }
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(muscle.tintColor.opacity(0.2), in: Capsule())
                                .overlay(Capsule().stroke(muscle.tintColor.opacity(0.4), lineWidth: 1))
                            }
                        }
                    }
                    
                    // Exercise Breakdown List
                    if !sortedExercises.isEmpty {
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(sortedExercises.prefix(3)) { ex in
                                HStack {
                                    Text("• \(ex.exerciseName)")
                                        .font(.system(size: 12, weight: .medium, design: .rounded))
                                        .foregroundStyle(Color.white.opacity(0.85))
                                        .lineLimit(1)
                                    Spacer()
                                    let topWeight = ex.sets.map { $0.weightKg }.max() ?? 0
                                    let setCount = ex.sets.count
                                    Text("\(setCount) set\(setCount == 1 ? "" : "s")\(topWeight > 0 ? " • \(formatWeight(topWeight))kg" : "")")
                                        .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(Color.white.opacity(0.6))
                                }
                            }
                            if sortedExercises.count > 3 {
                                Text("+\(sortedExercises.count - 3) more exercises")
                                    .font(.system(size: 10, weight: .medium, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.4))
                            }
                        }
                        .padding(.vertical, 2)
                    }
                    
                    Divider().opacity(0.12)
                    
                    // Stats Row: Sets & Volume
                    HStack(spacing: Spacing.md) {
                        let totalSets = session.totalSetsCompleted > 0 ? session.totalSetsCompleted : sortedExercises.map { $0.sets.count }.reduce(0, +)
                        Label("\(totalSets) set\(totalSets == 1 ? "" : "s")", systemImage: "checkmark.circle.fill")
                            .foregroundStyle(.green)
                        Spacer()
                        let vol = session.totalVolumeKg > 0 ? session.totalVolumeKg : sortedExercises.reduce(0.0) { sum, ex in sum + ex.sets.reduce(0.0) { $0 + ($1.weightKg * Double($1.reps)) } }
                        Label("\(Int(vol).formatted()) kg volume", systemImage: "scalemass.fill")
                            .foregroundStyle(SectionTheme.workouts.accentColor)
                    }
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("View or edit \(session.name) from \(session.date.formatted(date: .abbreviated, time: .shortened))")
            
            // Action: Repeat as Template (Part 3)
            HStack {
                Spacer()
                Button {
                    repeatWorkoutAsTemplate(session)
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.system(size: 11, weight: .bold))
                        Text("Repeat as Template")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(Color.cyan)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.cyan.opacity(0.12), in: Capsule())
                    .overlay(Capsule().stroke(Color.cyan.opacity(0.3), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
            .padding(.top, 2)
        }
        .padding(Spacing.md)
        .layeredGlass(accent: SectionTheme.workouts.accentColor, cornerRadius: CornerRadius.md)
    }
    
    private func formatWeight(_ weight: Double) -> String {
        if weight.rounded() == weight {
            return "\(Int(weight))"
        }
        return String(format: "%g", weight)
    }
    
    private func repeatWorkoutAsTemplate(_ template: WorkoutSession) {
        let newSession = WorkoutSession(
            name: template.name,
            date: Date(),
            notes: "Copied from \(template.date.formatted(date: .abbreviated, time: .omitted))"
        )
        let sortedTemplateExercises = template.exercises.sorted { $0.orderIndex < $1.orderIndex }
        for ex in sortedTemplateExercises {
            let newLog = ExerciseLog(
                exerciseId: ex.exerciseId,
                exerciseName: ex.exerciseName,
                primaryMuscle: ex.primaryMuscle,
                orderIndex: ex.orderIndex
            )
            let sortedSets = ex.sets.sorted { $0.setNumber < $1.setNumber }
            for set in sortedSets {
                let newSet = SetRecord(
                    setNumber: set.setNumber,
                    exerciseName: ex.exerciseName,
                    weightKg: set.weightKg,
                    reps: set.reps,
                    isCompleted: false,
                    isPR: false,
                    isWarmup: set.isWarmup,
                    restSeconds: set.restSeconds
                )
                newLog.sets.append(newSet)
            }
            newSession.exercises.append(newLog)
        }
        modelContext.insert(newSession)
        guard modelContext.safeSave(actionDescription: "loading workout template") else { return }
        
        activeLiveSession = newSession
        if let firstEx = newSession.exercises.sorted(by: { $0.orderIndex < $1.orderIndex }).first,
           let firstSet = firstEx.sets.sorted(by: { $0.setNumber < $1.setNumber }).first {
            ActivityCoordinator.shared.startWorkout(
                exerciseName: firstEx.exerciseName,
                currentSet: 1,
                totalSets: firstEx.sets.count,
                weightKg: firstSet.weightKg,
                reps: firstSet.reps
            )
        }
        AppFeedbackService.shared.showSuccess("Workout loaded from template!")
        HapticFeedbackManager.shared.success()
    }
}
