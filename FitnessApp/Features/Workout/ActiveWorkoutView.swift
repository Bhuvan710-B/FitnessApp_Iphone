import SwiftUI
import SwiftData

public struct ActiveWorkoutView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable public var session: WorkoutSession
    @Query(sort: \WorkoutSession.date, order: .reverse) private var allSessions: [WorkoutSession]
    @AppStorage("emberPersonalityTone") private var storedToneString: String = "Encouraging"
    
    @ObservedObject private var coordinator = ActivityCoordinator.shared
    
    @State private var showingExercisePicker = false
    @State private var elapsedSeconds: Int = 0
    @State private var sessionTimer: Timer?
    @State private var isTimerRunning: Bool = false
    
    // Ghost Lift Stage G2 State
    @State private var selectedGhostKind: GhostKind = .last
    @State private var lastCompletedGhostRest: Int? = nil
    
    // Rest Timer state
    @State private var isResting: Bool = false
    @State private var restSecondsRemaining: Int = 60
    @State private var restTotalSeconds: Int = 60
    @State private var restTimer: Timer?
    @State private var showPRBanner: Bool = false
    
    private struct ActivePlateTarget: Identifiable {
        let id = UUID()
        let exerciseId: UUID
        let setId: UUID?
        let initialWeight: Double
    }
    
    // QoL & Audit Features
    @State private var showingDiscardConfirmation: Bool = false
    @State private var isGymMode: Bool = false
    @State private var activePlateTarget: ActivePlateTarget? = nil
    @State private var showingVoiceSheet: Bool = false
    
    private var sortedExercises: [ExerciseLog] {
        session.exercises.sorted { $0.orderIndex < $1.orderIndex }
    }
    
    private var currentActiveExercise: ExerciseLog? {
        sortedExercises.first(where: { ex in ex.sets.contains { !$0.isCompleted } }) ?? sortedExercises.first
    }
    
    public init(session: WorkoutSession) {
        self.session = session
    }
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: Spacing.lg) {
                    // PR Celebration Sweep Banner
                    if showPRBanner {
                        HStack(spacing: 8) {
                            Image(systemName: "trophy.fill")
                                .font(.system(size: 20))
                                .foregroundStyle(.yellow)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("NEW PERSONAL RECORD! 🏆")
                                    .font(.system(size: 13, weight: .black, design: .rounded))
                                    .foregroundStyle(.yellow)
                                Text("Incredible progressive overload. Keep pushing!")
                                    .font(.system(size: 11, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.8))
                            }
                            Spacer()
                        }
                        .padding(Spacing.md)
                        .background(
                            LinearGradient(
                                colors: [Color.yellow.opacity(0.3), Color.orange.opacity(0.2)],
                                startPoint: .leading,
                                endPoint: .trailing
                            ),
                            in: RoundedRectangle(cornerRadius: CornerRadius.md)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: CornerRadius.md)
                                .stroke(Color.yellow.opacity(0.6), lineWidth: 1)
                        )
                        .transition(.move(edge: .top).combined(with: .opacity))
                    }
                    
                    // Session Metric Summary Header
                    sessionMetricsHeader
                    
                    // Ring-less Shrinking Rest Timer with Pulsing Glow & Ghost Rest Marker
                    if isResting {
                        ShrinkingRestProgressBar(
                            secondsRemaining: restSecondsRemaining,
                            totalSeconds: restTotalSeconds,
                            ghostRestSeconds: lastCompletedGhostRest
                        ) {
                            stopRestTimer()
                        }
                    }
                    
                    // Exercises in Session
                    if sortedExercises.isEmpty {
                        emptyExercisesCard
                    } else {
                        ForEach(sortedExercises) { exerciseLog in
                            exerciseCard(exerciseLog)
                        }
                    }
                    
                    // Add Exercise Button
                    Button {
                        showingExercisePicker = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "plus.circle.fill")
                                .font(.system(size: 16, weight: .bold))
                            Text("Add Exercise Movement")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Spacing.md)
                        .background(SectionTheme.workouts.accentColor)
                        .foregroundStyle(.white)
                        .clipShape(Capsule())
                        .shadow(color: SectionTheme.workouts.accentColor.opacity(0.4), radius: 12, x: 0, y: 6)
                    }
                    .padding(.top, Spacing.xs)
                }
                .padding(.horizontal, Spacing.md)
                .padding(.vertical, Spacing.md)
            }
            .scrollDismissesKeyboard(.immediately)
            .scrollIndicators(.hidden)
            }
            .dismissKeyboardOnTap()
            .navigationTitle(session.name)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Discard", role: .destructive) {
                        showingDiscardConfirmation = true
                    }
                    .accessibilityLabel("Discard workout")
                }
                
                ToolbarItemGroup(placement: .topBarTrailing) {
                    // Gym Mode Toggle
                    Button {
                        isGymMode.toggle()
                        UIApplication.shared.isIdleTimerDisabled = isGymMode
                        HapticFeedbackManager.shared.mediumImpact()
                        AppFeedbackService.shared.showSuccess(isGymMode ? "Gym Mode ON (Screen stays awake)" : "Gym Mode OFF")
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: isGymMode ? "flame.circle.fill" : "flame.circle")
                                .font(.system(size: 15))
                            Text(isGymMode ? "Gym" : "Normal")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                        }
                        .foregroundStyle(isGymMode ? Color.yellow : Color.white.opacity(0.6))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(isGymMode ? Color.yellow.opacity(0.18) : Color.white.opacity(0.06), in: Capsule())
                    }
                    .accessibilityLabel("Toggle Gym Mode")
                    
                    // Voice Log Button
                    Button {
                        showingVoiceSheet = true
                        HapticFeedbackManager.shared.lightImpact()
                    } label: {
                        Image(systemName: "mic.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(SectionTheme.workouts.accentColor)
                            .padding(6)
                            .background(Color.white.opacity(0.08), in: Circle())
                    }
                    .accessibilityLabel("Voice Log")
                    
                    Button("Finish") {
                        finishSession(discard: false)
                    }
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(.green)
                }
                
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        hideKeyboard()
                    }
                    .font(.system(size: 14, weight: .bold))
                }
            }
            .confirmationDialog(
                "Discard Workout?",
                isPresented: $showingDiscardConfirmation,
                titleVisibility: .visible
            ) {
                Button("Discard Workout", role: .destructive) {
                    finishSession(discard: true)
                }
                Button("Keep Lifting", role: .cancel) {}
            } message: {
                Text("Are you sure? Your sets and reps will not be saved.")
            }
            .sheet(item: $activePlateTarget) { target in
                PlateHelperSheet(initialWeight: target.initialWeight) { newWeight in
                    let targetExercise = sortedExercises.first(where: { $0.id == target.exerciseId }) ?? currentActiveExercise
                    if let ex = targetExercise {
                        let sortedSets = ex.sets.sorted { $0.setNumber < $1.setNumber }
                        if let activeSet = sortedSets.first(where: { $0.id == target.setId })
                            ?? sortedSets.first(where: { !$0.isCompleted })
                            ?? sortedSets.last {
                            activeSet.weightKg = newWeight
                            syncActiveSetParams(exerciseLog: ex, setRecord: activeSet)
                            _ = modelContext.safeSave(actionDescription: "applying plate weight")
                        }
                    }
                }
                .id(target.id)
            }
            .sheet(isPresented: $showingExercisePicker) {
                ExercisePickerView { exercise in
                    addExercise(exercise)
                }
            }
            .sheet(isPresented: $showingVoiceSheet) {
                VoiceLoggingSheet()
            }
            .onAppear {
                if elapsedSeconds == 0 && session.durationSeconds > 0 {
                    elapsedSeconds = session.durationSeconds
                }
                if !sortedExercises.isEmpty {
                    startStopwatch()
                }
                if ProcessInfo.processInfo.arguments.contains("-testCompleteFirstSet") {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
                        if let firstEx = sortedExercises.first,
                           let firstSet = firstEx.sets.sorted(by: { $0.setNumber < $1.setNumber }).first {
                            firstSet.isCompleted = true
                            lastCompletedGhostRest = 90
                            startRestTimer(seconds: 45, syncToCoordinator: true)
                            _ = modelContext.safeSave(actionDescription: "completing test set")
                        }
                    }
                }
            }
            .onDisappear {
                stopTimers()
            }
            .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("LiveWorkoutActionNotification"))) { notification in
                if let action = notification.userInfo?["action"] as? String {
                    handleIslandAction(action, state: nil)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("LiveWorkoutIslandActionNotification"))) { notification in
                let action = notification.userInfo?["action"] as? String ?? ""
                let state = notification.userInfo?["state"] as? WorkoutActivityAttributes.ContentState
                handleIslandAction(action, state: state)
            }
            .onReceive(NotificationCenter.default.publisher(for: NSNotification.Name("LiveWorkoutIslandStateChanged"))) { notification in
                if let state = notification.userInfo?["state"] as? WorkoutActivityAttributes.ContentState {
                    handleIslandStateChange(state)
                }
            }
        }
    }
    
    // MARK: - Subviews
    private var sessionMetricsHeader: some View {
        HStack(spacing: Spacing.md) {
            metricItem(label: "DURATION", value: formattedTime(elapsedSeconds), color: .white)
            Divider().frame(height: 32).opacity(0.3)
            metricItem(label: "VOLUME", value: "\(Int(session.totalVolumeKg)) kg", color: SectionTheme.workouts.accentColor)
            Divider().frame(height: 32).opacity(0.3)
            metricItem(label: "SETS DONE", value: "\(session.totalSetsCompleted)", color: .green)
        }
        .padding(Spacing.md)
        .layeredGlass(accent: SectionTheme.workouts.accentColor, cornerRadius: CornerRadius.md)
    }
    
    private func metricItem(label: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 9, weight: .black, design: .rounded))
                .tracking(1.2)
                .foregroundStyle(Color.white.opacity(0.5))
            Text(value)
                .font(.statNumber(18))
                .foregroundStyle(color)
                .contentTransition(.numericText())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var emptyExercisesCard: some View {
        VStack(spacing: Spacing.sm) {
            Image(systemName: "dumbbell.fill")
                .font(.system(size: 38))
                .foregroundStyle(SectionTheme.workouts.accentColor)
            Text("No Exercises Added")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            Text("Pick a compound or isolation movement to begin your live tracker.")
                .font(.system(size: 12, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.6))
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(Spacing.xxl)
        .layeredGlass(accent: SectionTheme.workouts.accentColor)
    }
    
    private func exerciseCard(_ exerciseLog: ExerciseLog) -> some View {
        let sortedSets = exerciseLog.sets.sorted { $0.setNumber < $1.setNumber }
        let tone = PersonalityTone(rawValue: storedToneString) ?? .encouraging
        let ghost = GhostEngine.shared.ghost(
            for: exerciseLog.exerciseName,
            exerciseId: exerciseLog.exerciseId,
            kind: selectedGhostKind,
            in: allSessions,
            currentSessionId: session.id
        )
        let comparison = GhostEngine.shared.compare(
            currentSets: sortedSets,
            ghost: ghost,
            tone: tone
        )
        let workingGhostSets = ghost?.workingSets ?? []
        let workingUserSets = sortedSets.filter { !$0.isWarmup }
        
        return VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(exerciseLog.exerciseName)
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(exerciseLog.primaryMuscle.rawValue)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(exerciseLog.primaryMuscle.tintColor)
                }
                Spacer()
                
                // Copy Last Set Button
                if !sortedSets.isEmpty {
                    Button {
                        copyLastSet(to: exerciseLog)
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: "doc.on.doc.fill")
                                .font(.system(size: 10))
                            Text("Copy Set")
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.08), in: Capsule())
                        .foregroundStyle(Color.white.opacity(0.8))
                    }
                    .accessibilityLabel("Copy last set")
                }
                
                // Plate Calculator Button
                Button {
                    hideKeyboard()
                    let activeSet = sortedSets.first(where: { !$0.isCompleted }) ?? sortedSets.last
                    activePlateTarget = ActivePlateTarget(
                        exerciseId: exerciseLog.id,
                        setId: activeSet?.id,
                        initialWeight: activeSet?.weightKg ?? 80.0
                    )
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "circle.grid.2x1.fill")
                            .font(.system(size: 10))
                        Text("Plates")
                            .font(.system(size: 10, weight: .bold, design: .rounded))
                    }
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.08), in: Capsule())
                    .foregroundStyle(Color.white.opacity(0.8))
                }
                .accessibilityLabel("Open plate helper")
                
                Button("+ Set") {
                    addSet(to: exerciseLog)
                }
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .padding(.horizontal, Spacing.sm)
                .padding(.vertical, 4)
                .background(SectionTheme.workouts.accentColor.opacity(0.2))
                .foregroundStyle(SectionTheme.workouts.accentColor)
                .clipShape(Capsule())
            }
            
            // Gym Mode Large Quick Steppers Bar
            if isGymMode, let targetSet = sortedSets.first(where: { !$0.isCompleted }) ?? sortedSets.last {
                HStack(spacing: 6) {
                    Text("Set \(targetSet.setNumber):")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .foregroundStyle(Color.yellow)
                    
                    gymStepperButton(label: "-2.5kg") {
                        targetSet.weightKg = max(0, targetSet.weightKg - 2.5)
                        syncActiveSetParams(exerciseLog: exerciseLog, setRecord: targetSet)
                    }
                    gymStepperButton(label: "+2.5kg") {
                        targetSet.weightKg = min(1000, targetSet.weightKg + 2.5)
                        syncActiveSetParams(exerciseLog: exerciseLog, setRecord: targetSet)
                    }
                    gymStepperButton(label: "+5kg") {
                        targetSet.weightKg = min(1000, targetSet.weightKg + 5.0)
                        syncActiveSetParams(exerciseLog: exerciseLog, setRecord: targetSet)
                    }
                    gymStepperButton(label: "+1 rep") {
                        targetSet.reps = min(500, targetSet.reps + 1)
                        syncActiveSetParams(exerciseLog: exerciseLog, setRecord: targetSet)
                    }
                }
                .padding(6)
                .background(Color.yellow.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.yellow.opacity(0.35), lineWidth: 1))
            }
            
            // Ghost Race Bar (Stage G2)
            GhostRaceBarView(
                exerciseName: exerciseLog.exerciseName,
                ghost: ghost,
                comparison: comparison,
                selectedKind: $selectedGhostKind,
                onSeedSampleGhost: {
                    seedSampleGhost(for: exerciseLog)
                }
            )
            .padding(.vertical, 2)
            
            Divider().opacity(0.2)
            
            ForEach(sortedSets) { setRecord in
                let matchingGhostSet: GhostSet? = {
                    if setRecord.isWarmup { return nil }
                    if let idx = workingUserSets.firstIndex(where: { $0.id == setRecord.id }), idx < workingGhostSets.count {
                        return workingGhostSets[idx]
                    }
                    return nil
                }()
                
                SetRowView(
                    setRecord: setRecord,
                    ghostSet: matchingGhostSet,
                    isInitiallyExpanded: ProcessInfo.processInfo.arguments.contains("-testExpandSet") && setRecord.setNumber == 2,
                    onCompleteSet: { isPR in
                        lastCompletedGhostRest = matchingGhostSet?.restSeconds ?? 90
                        handleSetCompletion(exerciseLog: exerciseLog, setRecord: setRecord, isPR: isPR)
                    },
                    onParamChange: {
                        syncActiveSetParams(exerciseLog: exerciseLog, setRecord: setRecord)
                    }
                )
            }
        }
        .padding(Spacing.md)
        .layeredGlass(accent: exerciseLog.primaryMuscle.tintColor, cornerRadius: CornerRadius.lg)
    }
    
    private func seedSampleGhost(for exerciseLog: ExerciseLog) {
        let pastSession = WorkoutSession(
            name: "Previous \(exerciseLog.exerciseName) Session",
            date: Date().addingTimeInterval(-86400 * 2),
            isCompleted: true,
            notes: "Historical session baseline"
        )
        pastSession.durationSeconds = 2700
        pastSession.completedAt = pastSession.date
        let pastLog = ExerciseLog(
            exerciseId: exerciseLog.exerciseId,
            exerciseName: exerciseLog.exerciseName,
            primaryMuscle: exerciseLog.primaryMuscle,
            orderIndex: 0
        )
        let sortedSets = exerciseLog.sets.sorted { $0.setNumber < $1.setNumber }
        let baseWeight = sortedSets.first?.weightKg ?? 80.0
        let baseReps = sortedSets.first?.reps ?? 6
        
        let s1 = SetRecord(setNumber: 1, weightKg: baseWeight, reps: baseReps, isCompleted: true)
        s1.restSeconds = 90
        let s2 = SetRecord(setNumber: 2, weightKg: baseWeight, reps: baseReps, isCompleted: true)
        s2.restSeconds = 90
        let s3 = SetRecord(setNumber: 3, weightKg: baseWeight, reps: max(4, baseReps - 1), isCompleted: true)
        s3.restSeconds = 90
        
        modelContext.insert(s1)
        modelContext.insert(s2)
        modelContext.insert(s3)
        pastLog.sets = [s1, s2, s3]
        modelContext.insert(pastLog)
        pastSession.exercises = [pastLog]
        modelContext.insert(pastSession)
        _ = modelContext.safeSave(actionDescription: "seeding ghost baseline")
        HapticFeedbackManager.shared.success()
    }
    
    // MARK: - Actions
    private func addExercise(_ item: ExerciseItem) {
        let isFirst = sortedExercises.isEmpty
        let nextOrder = (sortedExercises.last?.orderIndex ?? -1) + 1
        let log = ExerciseLog(
            exerciseId: item.id,
            exerciseName: item.name,
            primaryMuscle: item.primaryMuscle,
            orderIndex: nextOrder
        )
        for i in 1...item.defaultSets {
            let set = SetRecord(setNumber: i, weightKg: 20.0, reps: item.defaultReps)
            log.sets.append(set)
        }
        session.exercises.append(log)
        _ = modelContext.safeSave(actionDescription: "adding exercise to workout")
        
        if isFirst {
            startStopwatch()
            coordinator.startWorkout(
                exerciseName: item.name,
                currentSet: 1,
                totalSets: item.defaultSets,
                weightKg: 20.0,
                reps: item.defaultReps
            )
        }
    }
    
    private func addSet(to log: ExerciseLog) {
        let sortedSets = log.sets.sorted { $0.setNumber < $1.setNumber }
        let last = sortedSets.last
        let lastWeight = last?.weightKg ?? 20.0
        let lastReps = last?.reps ?? 10
        let nextNumber = (last?.setNumber ?? 0) + 1
        let newSet = SetRecord(setNumber: nextNumber, weightKg: lastWeight, reps: lastReps)
        log.sets.append(newSet)
        _ = modelContext.safeSave(actionDescription: "adding set")
        
        let updatedSorted = log.sets.sorted { $0.setNumber < $1.setNumber }
        let activeSet = updatedSorted.first(where: { !$0.isCompleted }) ?? newSet
        coordinator.updateWorkoutProgress(
            exerciseName: log.exerciseName,
            currentSet: activeSet.setNumber,
            totalSets: updatedSorted.count,
            weightKg: activeSet.weightKg,
            reps: activeSet.reps,
            pose: isResting ? "resting" : "idle",
            isResting: isResting,
            restEndDate: isResting ? Date().addingTimeInterval(TimeInterval(restSecondsRemaining)) : nil,
            restTotalSeconds: restTotalSeconds
        )
    }
    
    private func syncActiveSetParams(exerciseLog: ExerciseLog, setRecord: SetRecord) {
        _ = modelContext.safeSave(actionDescription: "updating set parameters")
        let sortedSets = exerciseLog.sets.sorted { $0.setNumber < $1.setNumber }
        let activeSet = sortedSets.first(where: { !$0.isCompleted }) ?? sortedSets.last
        if activeSet?.id == setRecord.id {
            coordinator.updateWorkoutProgress(
                exerciseName: exerciseLog.exerciseName,
                currentSet: setRecord.setNumber,
                totalSets: sortedSets.count,
                weightKg: setRecord.weightKg,
                reps: setRecord.reps,
                pose: isResting ? "resting" : "idle",
                isResting: isResting,
                restEndDate: isResting ? Date().addingTimeInterval(TimeInterval(restSecondsRemaining)) : nil,
                restTotalSeconds: restTotalSeconds
            )
        }
    }
    
    private func handleSetCompletion(exerciseLog: ExerciseLog, setRecord: SetRecord, isPR: Bool) {
        if isPR {
            withAnimation(.spring(response: 0.5)) {
                showPRBanner = true
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
                withAnimation { showPRBanner = false }
            }
        }
        
        let sortedSets = exerciseLog.sets.sorted { $0.setNumber < $1.setNumber }
        let allCompleted = sortedSets.allSatisfy { $0.isCompleted }
        
        if allCompleted {
            stopRestTimer(syncToCoordinator: false)
            coordinator.updateWorkoutProgress(
                exerciseName: exerciseLog.exerciseName,
                currentSet: sortedSets.count,
                totalSets: sortedSets.count,
                weightKg: setRecord.weightKg,
                reps: setRecord.reps,
                pose: "celebrate",
                isResting: false,
                restEndDate: nil,
                restTotalSeconds: 60
            )
        } else {
            startRestTimer(seconds: 60, syncToCoordinator: false)
            
            // Sync to Dynamic Island Live Activity
            coordinator.updateWorkoutProgress(
                exerciseName: exerciseLog.exerciseName,
                currentSet: setRecord.setNumber,
                totalSets: sortedSets.count,
                weightKg: setRecord.weightKg,
                reps: setRecord.reps,
                pose: "resting",
                isResting: true,
                restEndDate: Date().addingTimeInterval(60),
                restTotalSeconds: 60
            )
        }
        _ = modelContext.safeSave(actionDescription: "saving completed set")
    }
    
    private func startStopwatch() {
        guard !isTimerRunning else { return }
        isTimerRunning = true
        sessionTimer?.invalidate()
        sessionTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            Task { @MainActor in
                elapsedSeconds += 1
                session.durationSeconds = elapsedSeconds
            }
        }
    }
    
    private func startRestTimer(seconds: Int, syncToCoordinator: Bool = true) {
        restTimer?.invalidate()
        restSecondsRemaining = seconds
        restTotalSeconds = max(seconds, 60)
        isResting = true
        
        if syncToCoordinator, let currentExercise = currentActiveExercise {
            let sortedSets = currentExercise.sets.sorted { $0.setNumber < $1.setNumber }
            let nextUncompleted = sortedSets.first(where: { !$0.isCompleted }) ?? sortedSets.last
            coordinator.updateWorkoutProgress(
                exerciseName: currentExercise.exerciseName,
                currentSet: nextUncompleted?.setNumber ?? max(1, sortedSets.count),
                totalSets: sortedSets.count,
                weightKg: nextUncompleted?.weightKg ?? 60.0,
                reps: nextUncompleted?.reps ?? 10,
                pose: "resting",
                isResting: true,
                restEndDate: Date().addingTimeInterval(TimeInterval(seconds)),
                restTotalSeconds: max(seconds, 60)
            )
        }
        
        restTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            Task { @MainActor in
                if restSecondsRemaining > 1 {
                    restSecondsRemaining -= 1
                } else {
                    stopRestTimer(syncToCoordinator: true)
                }
            }
        }
    }
    
    private func stopRestTimer(syncToCoordinator: Bool = true) {
        restTimer?.invalidate()
        restTimer = nil
        isResting = false
        
        if syncToCoordinator, let currentExercise = currentActiveExercise {
            let sortedSets = currentExercise.sets.sorted { $0.setNumber < $1.setNumber }
            let nextUncompleted = sortedSets.first(where: { !$0.isCompleted })
            let nextSetNumber = nextUncompleted?.setNumber ?? sortedSets.count
            let weight = nextUncompleted?.weightKg ?? (sortedSets.last?.weightKg ?? 60.0)
            let reps = nextUncompleted?.reps ?? (sortedSets.last?.reps ?? 10)
            let allDone = sortedSets.allSatisfy { $0.isCompleted }
            
            coordinator.updateWorkoutProgress(
                exerciseName: currentExercise.exerciseName,
                currentSet: nextSetNumber,
                totalSets: sortedSets.count,
                weightKg: weight,
                reps: reps,
                pose: allDone ? "celebrate" : "idle",
                isResting: false,
                restEndDate: nil,
                restTotalSeconds: 60
            )
        }
    }
    
    // MARK: - Dynamic Island Bidirectional Sync Handlers
    private func handleIslandAction(_ action: String, state: WorkoutActivityAttributes.ContentState?) {
        guard let exercise = currentActiveExercise else { return }
        let sortedSets = exercise.sets.sorted { $0.setNumber < $1.setNumber }
        
        switch action {
        case "completeSet":
            if let uncompleted = sortedSets.first(where: { !$0.isCompleted }) {
                withAnimation(.spring(response: 0.35)) {
                    uncompleted.isCompleted = true
                    _ = modelContext.safeSave(actionDescription: "completing set from Island")
                }
                HapticFeedbackManager.shared.success()
                
                let allDone = sortedSets.allSatisfy { $0.isCompleted }
                if allDone {
                    stopRestTimer(syncToCoordinator: false)
                } else {
                    let remainingSeconds = state?.restEndDate.map { max(1, Int($0.timeIntervalSinceNow)) } ?? 60
                    startRestTimer(seconds: remainingSeconds, syncToCoordinator: false)
                }
            }
        case "skipRest":
            stopRestTimer(syncToCoordinator: false)
            HapticFeedbackManager.shared.lightImpact()
        case "endWorkout":
            finishSession(discard: false)
        default:
            if let state = state {
                handleIslandStateChange(state)
            }
        }
    }
    
    private func handleIslandStateChange(_ state: WorkoutActivityAttributes.ContentState) {
        if state.isEndingSummary {
            finishSession(discard: false)
            return
        }
        
        guard let exercise = currentActiveExercise else { return }
        let sortedSets = exercise.sets.sorted { $0.setNumber < $1.setNumber }
        
        // If island is resting but app is not resting
        if state.isResting && !isResting {
            if let uncompleted = sortedSets.first(where: { !$0.isCompleted }) {
                withAnimation(.spring(response: 0.3)) {
                    uncompleted.isCompleted = true
                    _ = modelContext.safeSave(actionDescription: "syncing Island set completion")
                }
            }
            let secs = state.restEndDate.map { max(1, Int($0.timeIntervalSinceNow)) } ?? 60
            startRestTimer(seconds: secs, syncToCoordinator: false)
        } else if !state.isResting && isResting {
            // If island skipped rest
            stopRestTimer(syncToCoordinator: false)
        }
    }
    
    private func stopTimers() {
        isTimerRunning = false
        sessionTimer?.invalidate()
        sessionTimer = nil
        restTimer?.invalidate()
        restTimer = nil
        UIApplication.shared.isIdleTimerDisabled = false
    }
    
    private func copyLastSet(to log: ExerciseLog) {
        let sortedSets = log.sets.sorted { $0.setNumber < $1.setNumber }
        guard let last = sortedSets.last else { return }
        let newSet = SetRecord(
            setNumber: last.setNumber + 1,
            weightKg: last.weightKg,
            reps: last.reps,
            isCompleted: false,
            isWarmup: last.isWarmup,
            restSeconds: last.restSeconds
        )
        log.sets.append(newSet)
        if modelContext.safeSave(actionDescription: "copying last set") {
            let updatedSorted = log.sets.sorted { $0.setNumber < $1.setNumber }
            let activeSet = updatedSorted.first(where: { !$0.isCompleted }) ?? newSet
            coordinator.updateWorkoutProgress(
                exerciseName: log.exerciseName,
                currentSet: activeSet.setNumber,
                totalSets: updatedSorted.count,
                weightKg: activeSet.weightKg,
                reps: activeSet.reps,
                pose: isResting ? "resting" : "idle",
                isResting: isResting,
                restEndDate: isResting ? Date().addingTimeInterval(TimeInterval(restSecondsRemaining)) : nil,
                restTotalSeconds: restTotalSeconds
            )
            HapticFeedbackManager.shared.lightImpact()
            AppFeedbackService.shared.showSuccess("Copied Set \(last.setNumber) (\(formatWeight(last.weightKg))kg × \(last.reps))")
        }
    }
    
    private func gymStepperButton(label: String, action: @escaping () -> Void) -> some View {
        Button(action: {
            action()
            HapticFeedbackManager.shared.mediumImpact()
        }) {
            Text(label)
                .font(.system(size: 13, weight: .black, design: .rounded))
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(Color.yellow, in: RoundedRectangle(cornerRadius: 8))
        }
    }
    
    private func formatWeight(_ weight: Double) -> String {
        if weight.rounded() == weight {
            return "\(Int(weight))"
        }
        return String(format: "%g", weight)
    }
    
    private func finishSession(discard: Bool) {
        stopTimers()
        if discard {
            coordinator.cancelWorkoutImmediately()
            let context = modelContext
            let name = session.name
            let notes = session.notes
            let duration = elapsedSeconds
            let exercisesData = sortedExercises.map { ex in
                (
                    ex.exerciseId,
                    ex.exerciseName,
                    ex.primaryMuscle,
                    ex.orderIndex,
                    ex.sets.sorted { $0.setNumber < $1.setNumber }.map {
                        ($0.setNumber, $0.weightKg, $0.reps, $0.isCompleted, $0.isWarmup, $0.restSeconds)
                    }
                )
            }
            modelContext.delete(session)
            if modelContext.safeSave(actionDescription: "discarding session") {
                AppFeedbackService.shared.showUndo("Discarded '\(name)'") {
                    let restored = WorkoutSession(name: name, date: Date(), isCompleted: false, notes: notes)
                    restored.durationSeconds = duration
                    for exData in exercisesData {
                        let log = ExerciseLog(
                            exerciseId: exData.0,
                            exerciseName: exData.1,
                            primaryMuscle: exData.2,
                            orderIndex: exData.3
                        )
                        for sData in exData.4 {
                            log.sets.append(SetRecord(setNumber: sData.0, weightKg: sData.1, reps: sData.2, isCompleted: sData.3, isWarmup: sData.4, restSeconds: sData.5))
                        }
                        restored.exercises.append(log)
                    }
                    context.insert(restored)
                    if context.safeSave(actionDescription: "restoring discarded workout") {
                        NotificationCenter.default.post(name: NSNotification.Name("ReopenRestoredWorkoutSession"), object: restored)
                    }
                }
                dismiss()
            }
        } else {
            let totalVol = session.totalVolumeKg
            let setsCount = session.totalSetsCompleted
            session.isCompleted = true
            session.completedAt = Date()
            session.durationSeconds = elapsedSeconds
            
            // Rule G2: Save this session as future ghost snapshot
            for exLog in sortedExercises {
                let sortedSets = exLog.sets.sorted { $0.setNumber < $1.setNumber }
                let workingSets = sortedSets.filter { $0.isCompleted && !$0.isWarmup }
                if !workingSets.isEmpty {
                    let ghostSets = workingSets.enumerated().map { (idx, set) in
                        GhostSet(
                            setNumber: idx + 1,
                            weightKg: set.weightKg,
                            reps: set.reps,
                            restSeconds: set.restSeconds,
                            isWarmup: false
                        )
                    }
                    let snapshot = GhostSnapshot(
                        exerciseId: exLog.exerciseId,
                        exerciseName: exLog.exerciseName,
                        sourceSessionId: session.id,
                        kind: .last,
                        sets: ghostSets
                    )
                    modelContext.insert(snapshot)
                    
                    // Record Ghost race outcome if this exercise raced a ghost (Part 3)
                    if let ghost = GhostEngine.shared.ghost(for: exLog.exerciseName, exerciseId: exLog.exerciseId, kind: selectedGhostKind, in: allSessions, currentSessionId: session.id) {
                        let final = GhostEngine.shared.finalScore(exerciseName: exLog.exerciseName, session: session, ghost: ghost)
                        GhostEngine.shared.recordRace(
                            exerciseName: exLog.exerciseName,
                            didBeatGhost: final.isWinner,
                            volumeDeltaKg: final.totalVolumeDelta,
                            beatenSetsCount: final.countOfSetsBeaten,
                            totalSetsCount: final.countOfSetsBeaten + final.countOfSetsLost + final.countOfSetsTied
                        )
                    }
                }
            }
            if modelContext.safeSave(actionDescription: "saving completed workout") {
                coordinator.endWorkout(
                    xpEarned: 86,
                    evolutionProgress: 0.65,
                    totalDurationSeconds: elapsedSeconds,
                    totalVolumeKg: totalVol,
                    totalSets: setsCount > 0 ? setsCount : (sortedExercises.first?.sets.count ?? 3)
                )
                dismiss()
            }
        }
    }
    
    private func formattedTime(_ totalSecs: Int) -> String {
        let mins = totalSecs / 60
        let secs = totalSecs % 60
        return String(format: "%02d:%02d", mins, secs)
    }
}
