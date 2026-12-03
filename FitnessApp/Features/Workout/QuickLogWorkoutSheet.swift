import SwiftUI
import SwiftData

public struct QuickLogWorkoutSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    
    public var targetDate: Date
    public var initialSplit: String
    
    @State private var sessionTitle: String = "Push Day Workout"
    @State private var selectedSplit: String = "Push Day"
    @State private var durationMinutes: Int = 45
    @State private var loggedExercises: [LoggedExerciseDraft] = []
    
    @State private var showingAddExerciseSheet: Bool = false
    
    public struct LoggedExerciseDraft: Identifiable {
        public let id = UUID()
        public var name: String
        public var muscle: MuscleGroup
        public var sets: [SetDraft]
    }
    
    public struct SetDraft: Identifiable {
        public let id = UUID()
        public var setNumber: Int
        public var weightKg: Double
        public var reps: Int
    }
    
    let splitPresets = ["Push Day", "Pull Day", "Leg Day", "Upper Body", "Full Body", "Custom"]
    
    public init(targetDate: Date = Date(), initialSplit: String? = nil) {
        self.targetDate = targetDate
        let resolvedSplit = initialSplit ?? "Push Day"
        self.initialSplit = resolvedSplit
        self._selectedSplit = State(initialValue: resolvedSplit)
    }
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: "#06070B").ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: Spacing.lg) {
                        // Split Presets Quick Pills
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text("SELECT TEMPLATE OR SPLIT")
                            .font(.system(size: 10, weight: .black, design: .rounded))
                            .tracking(1.2)
                            .foregroundStyle(SectionTheme.workouts.accentColor)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(splitPresets, id: \.self) { preset in
                                    let isSelected = selectedSplit == preset
                                    Button {
                                        selectedSplit = preset
                                        applySplitPreset(preset)
                                    } label: {
                                        Text(preset)
                                            .font(.system(size: 12, weight: isSelected ? .bold : .medium, design: .rounded))
                                            .foregroundStyle(isSelected ? .black : .white)
                                            .padding(.horizontal, 14)
                                            .padding(.vertical, 8)
                                            .background(
                                                Capsule().fill(isSelected ? SectionTheme.workouts.accentColor : Color.white.opacity(0.08))
                                            )
                                    }
                                }
                            }
                        }
                    }
                    
                    // Session Name & Date Header
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        HStack {
                            Text("SESSION NAME")
                                .font(.system(size: 10, weight: .black, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.5))
                            Spacer()
                            Text(targetDate.formatted(date: .abbreviated, time: .omitted))
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(SectionTheme.workouts.accentColor)
                        }
                        
                        TextField("e.g. Chest & Triceps Overload", text: $sessionTitle)
                            .font(.system(size: 15, weight: .semibold, design: .rounded))
                            .padding(12)
                            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
                    }
                    
                    // Duration & Calculated Summary Row
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("DURATION")
                                .font(.system(size: 9, weight: .black, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.5))
                            HStack {
                                Text("\(durationMinutes) min")
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                Spacer()
                                Stepper("", value: $durationMinutes, in: 10...180, step: 5)
                                    .labelsHidden()
                            }
                        }
                        .padding(12)
                        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 12))
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("TOTAL VOLUME")
                                .font(.system(size: 9, weight: .black, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.5))
                            Text("\(Int(totalVolume)) kg")
                                .font(.system(size: 16, weight: .black, design: .rounded))
                                .foregroundStyle(SectionTheme.workouts.accentColor)
                        }
                        .padding(12)
                        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 12))
                        
                        VStack(alignment: .leading, spacing: 4) {
                            Text("SETS")
                                .font(.system(size: 9, weight: .black, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.5))
                            Text("\(totalSetsCount)")
                                .font(.system(size: 16, weight: .black, design: .rounded))
                                .foregroundStyle(Color(hex: "#73F233"))
                        }
                        .padding(12)
                        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 12))
                    }
                    
                    // Exercise & Sets Section
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        HStack {
                            Text("EXERCISES, SETS & WEIGHT")
                                .font(.system(size: 11, weight: .black, design: .rounded))
                                .tracking(1.2)
                                .foregroundStyle(.white)
                            Spacer()
                            Button {
                                showingAddExerciseSheet = true
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "plus.circle.fill")
                                    Text("Add Exercise")
                                }
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(SectionTheme.workouts.accentColor)
                            }
                        }
                        
                        if loggedExercises.isEmpty {
                            VStack(spacing: 6) {
                                Image(systemName: "dumbbell")
                                    .font(.system(size: 28))
                                    .foregroundStyle(Color.white.opacity(0.3))
                                Text("No exercises logged yet")
                                    .font(.system(size: 13, weight: .medium, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.5))
                                Text("Pick a template above or tap '+ Add Exercise'")
                                    .font(.system(size: 11, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.35))
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, Spacing.xl)
                            .background(Color.white.opacity(0.03), in: RoundedRectangle(cornerRadius: 14))
                        } else {
                            ForEach($loggedExercises) { $exerciseDraft in
                                exerciseDraftCard(draft: $exerciseDraft)
                            }
                        }
                    }
                    
                    // Save Workout Log Button
                    Button {
                        hideKeyboard()
                        DispatchQueue.main.async {
                            saveWorkoutLog()
                        }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 16, weight: .bold))
                            Text("Save Completed Workout (\(totalSetsCount) Sets)")
                                .font(.system(size: 15, weight: .bold, design: .rounded))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, Spacing.md)
                        .background(
                            LinearGradient(
                                colors: [SectionTheme.workouts.accentColor, SectionTheme.workouts.secondaryColor],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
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
            .navigationTitle("Log Completed Workout")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        ActivityCoordinator.shared.endWorkoutLogging()
                        dismiss()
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
                if loggedExercises.isEmpty {
                    selectedSplit = initialSplit
                    applySplitPreset(initialSplit)
                }
                if ProcessInfo.processInfo.arguments.contains("-testAddExercise") {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        showingAddExerciseSheet = true
                    }
                }
            }
            .onDisappear {
                ActivityCoordinator.shared.endWorkoutLogging()
            }
            .onChange(of: scenePhase) { _, newPhase in
                if newPhase == .background || newPhase == .inactive {
                    ActivityCoordinator.shared.startWorkoutLogging(sessionTitle: sessionTitle)
                }
            }
            .sheet(isPresented: $showingAddExerciseSheet) {
                ExercisePickerView { item in
                    var newSets: [SetDraft] = []
                    let setCount = max(1, item.defaultSets)
                    for i in 1...setCount {
                        newSets.append(SetDraft(setNumber: i, weightKg: 50.0, reps: item.defaultReps))
                    }
                    loggedExercises.append(LoggedExerciseDraft(name: item.name, muscle: item.primaryMuscle, sets: newSets))
                }
            }
        }
    }
    
    // MARK: - Exercise Draft Card
    private func exerciseDraftCard(draft: Binding<LoggedExerciseDraft>) -> some View {
        let currentDraft = draft.wrappedValue
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(currentDraft.name)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(currentDraft.muscle.rawValue)
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(currentDraft.muscle.tintColor)
                }
                Spacer()
                
                Button {
                    addSet(to: currentDraft.id)
                } label: {
                    Text("+ Set")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(SectionTheme.workouts.accentColor.opacity(0.2))
                        .foregroundStyle(SectionTheme.workouts.accentColor)
                        .clipShape(Capsule())
                }
                
                Button {
                    removeExercise(id: currentDraft.id)
                } label: {
                    Image(systemName: "trash")
                        .font(.system(size: 12))
                        .foregroundStyle(Color.red.opacity(0.7))
                        .padding(6)
                }
            }
            
            Divider().opacity(0.15)
            
            // Set Rows
            VStack(spacing: 8) {
                ForEach(draft.sets) { $setItem in
                    HStack(spacing: 6) {
                        Text("Set \(setItem.setNumber)")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.6))
                            .frame(width: 36, alignment: .leading)
                        
                        // Weight Input & Steppers
                        HStack(spacing: 2) {
                            TextField("0", value: $setItem.weightKg, format: .number)
                                .keyboardType(.decimalPad)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .frame(width: 38)
                                .multilineTextAlignment(.center)
                                .padding(.vertical, 3)
                                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 4))
                                .onChange(of: setItem.weightKg) { _, newVal in
                                    if newVal < 0 { setItem.weightKg = 0 }
                                    else if newVal > 1000 { setItem.weightKg = 1000 }
                                }
                            
                            Text("kg")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(Color.white.opacity(0.5))
                                .fixedSize()
                            
                            Button("-5") {
                                setItem.weightKg = max(0, setItem.weightKg - 5)
                            }
                            .font(.system(size: 9, weight: .bold))
                            .frame(width: 22, height: 20)
                            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 4))
                            
                            Button("+5") {
                                setItem.weightKg = min(1000, setItem.weightKg + 5)
                            }
                            .font(.system(size: 9, weight: .bold))
                            .frame(width: 22, height: 20)
                            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 4))
                        }
                        .padding(.horizontal, 4)
                        .padding(.vertical, 3)
                        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 6))
                        
                        Spacer(minLength: 4)
                        
                        // Reps Input & Steppers
                        HStack(spacing: 2) {
                            TextField("0", value: $setItem.reps, format: .number)
                                .keyboardType(.numberPad)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .frame(width: 28)
                                .multilineTextAlignment(.center)
                                .padding(.vertical, 3)
                                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 4))
                                .onChange(of: setItem.reps) { _, newVal in
                                    if newVal < 1 { setItem.reps = 1 }
                                    else if newVal > 500 { setItem.reps = 500 }
                                }
                            
                            Text("reps")
                                .font(.system(size: 10, weight: .semibold))
                                .foregroundStyle(Color.white.opacity(0.5))
                                .fixedSize()
                            
                            Button("-1") {
                                if setItem.reps > 1 {
                                    setItem.reps -= 1
                                }
                            }
                            .font(.system(size: 9, weight: .bold))
                            .frame(width: 20, height: 20)
                            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 4))
                            
                            Button("+1") {
                                setItem.reps = min(500, setItem.reps + 1)
                            }
                            .font(.system(size: 9, weight: .bold))
                            .frame(width: 20, height: 20)
                            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 4))
                        }
                        .padding(.horizontal, 4)
                        .padding(.vertical, 3)
                        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 6))
                        
                        // Delete Set
                        Button {
                            removeSet(exerciseId: currentDraft.id, setId: setItem.id)
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(Color.white.opacity(0.3))
                                .padding(4)
                        }
                    }
                }
            }
        }
        .padding(Spacing.md)
        .layeredGlass(accent: currentDraft.muscle.tintColor, cornerRadius: CornerRadius.md)
    }
    
    // MARK: - Calculations & Actions
    private var totalSetsCount: Int {
        loggedExercises.reduce(0) { $0 + $1.sets.count }
    }
    
    private var totalVolume: Double {
        loggedExercises.reduce(0.0) { sum, ex in
            sum + ex.sets.reduce(0.0) { $0 + ($1.weightKg * Double($1.reps)) }
        }
    }
    
    private func addSet(to exerciseId: UUID) {
        guard let exerciseIndex = loggedExercises.firstIndex(where: { $0.id == exerciseId }) else { return }
        let lastWeight = loggedExercises[exerciseIndex].sets.last?.weightKg ?? 50.0
        let lastReps = loggedExercises[exerciseIndex].sets.last?.reps ?? 10
        let newSetNumber = loggedExercises[exerciseIndex].sets.count + 1
        loggedExercises[exerciseIndex].sets.append(SetDraft(setNumber: newSetNumber, weightKg: lastWeight, reps: lastReps))
    }
    
    private func removeExercise(id: UUID) {
        loggedExercises.removeAll { $0.id == id }
    }
    
    private func removeSet(exerciseId: UUID, setId: UUID) {
        guard let exerciseIndex = loggedExercises.firstIndex(where: { $0.id == exerciseId }) else { return }
        loggedExercises[exerciseIndex].sets.removeAll { $0.id == setId }
        for i in 0..<loggedExercises[exerciseIndex].sets.count {
            loggedExercises[exerciseIndex].sets[i].setNumber = i + 1
        }
    }
    
    private func applySplitPreset(_ preset: String) {
        switch preset {
        case "Push Day":
            sessionTitle = "Push Day (Chest, Shoulders & Triceps)"
            loggedExercises = [
                LoggedExerciseDraft(name: "Barbell Bench Press", muscle: .chest, sets: [
                    SetDraft(setNumber: 1, weightKg: 70.0, reps: 10),
                    SetDraft(setNumber: 2, weightKg: 75.0, reps: 8),
                    SetDraft(setNumber: 3, weightKg: 80.0, reps: 6)
                ]),
                LoggedExerciseDraft(name: "Dumbbell Shoulder Press", muscle: .shoulders, sets: [
                    SetDraft(setNumber: 1, weightKg: 20.0, reps: 10),
                    SetDraft(setNumber: 2, weightKg: 22.0, reps: 10),
                    SetDraft(setNumber: 3, weightKg: 24.0, reps: 8)
                ]),
                LoggedExerciseDraft(name: "Tricep Rope Pushdown", muscle: .triceps, sets: [
                    SetDraft(setNumber: 1, weightKg: 25.0, reps: 12),
                    SetDraft(setNumber: 2, weightKg: 30.0, reps: 10),
                    SetDraft(setNumber: 3, weightKg: 30.0, reps: 10)
                ])
            ]
        case "Pull Day":
            sessionTitle = "Pull Day (Back & Biceps)"
            loggedExercises = [
                LoggedExerciseDraft(name: "Barbell Deadlift", muscle: .back, sets: [
                    SetDraft(setNumber: 1, weightKg: 100.0, reps: 6),
                    SetDraft(setNumber: 2, weightKg: 110.0, reps: 6),
                    SetDraft(setNumber: 3, weightKg: 120.0, reps: 4)
                ]),
                LoggedExerciseDraft(name: "Lat Pulldown", muscle: .back, sets: [
                    SetDraft(setNumber: 1, weightKg: 55.0, reps: 10),
                    SetDraft(setNumber: 2, weightKg: 60.0, reps: 10),
                    SetDraft(setNumber: 3, weightKg: 65.0, reps: 8)
                ]),
                LoggedExerciseDraft(name: "Barbell Bicep Curl", muscle: .biceps, sets: [
                    SetDraft(setNumber: 1, weightKg: 25.0, reps: 10),
                    SetDraft(setNumber: 2, weightKg: 27.5, reps: 10),
                    SetDraft(setNumber: 3, weightKg: 30.0, reps: 8)
                ])
            ]
        case "Leg Day":
            sessionTitle = "Leg Day (Quads & Hamstrings)"
            loggedExercises = [
                LoggedExerciseDraft(name: "Barbell Squat", muscle: .legs, sets: [
                    SetDraft(setNumber: 1, weightKg: 80.0, reps: 8),
                    SetDraft(setNumber: 2, weightKg: 90.0, reps: 8),
                    SetDraft(setNumber: 3, weightKg: 100.0, reps: 6)
                ]),
                LoggedExerciseDraft(name: "Leg Press", muscle: .legs, sets: [
                    SetDraft(setNumber: 1, weightKg: 140.0, reps: 10),
                    SetDraft(setNumber: 2, weightKg: 160.0, reps: 10),
                    SetDraft(setNumber: 3, weightKg: 180.0, reps: 8)
                ]),
                LoggedExerciseDraft(name: "Standing Calf Raise", muscle: .legs, sets: [
                    SetDraft(setNumber: 1, weightKg: 50.0, reps: 15),
                    SetDraft(setNumber: 2, weightKg: 55.0, reps: 15),
                    SetDraft(setNumber: 3, weightKg: 60.0, reps: 12)
                ])
            ]
        case "Upper Body":
            sessionTitle = "Upper Body Hypertrophy"
            loggedExercises = [
                LoggedExerciseDraft(name: "Incline DB Press", muscle: .chest, sets: [
                    SetDraft(setNumber: 1, weightKg: 24.0, reps: 10),
                    SetDraft(setNumber: 2, weightKg: 26.0, reps: 8)
                ]),
                LoggedExerciseDraft(name: "Chest Supported Row", muscle: .back, sets: [
                    SetDraft(setNumber: 1, weightKg: 30.0, reps: 10),
                    SetDraft(setNumber: 2, weightKg: 35.0, reps: 8)
                ]),
                LoggedExerciseDraft(name: "Dumbbell Lateral Raise", muscle: .shoulders, sets: [
                    SetDraft(setNumber: 1, weightKg: 10.0, reps: 15),
                    SetDraft(setNumber: 2, weightKg: 12.0, reps: 12)
                ])
            ]
        case "Full Body":
            sessionTitle = "Full Body Power"
            loggedExercises = [
                LoggedExerciseDraft(name: "Barbell Squat", muscle: .legs, sets: [
                    SetDraft(setNumber: 1, weightKg: 80.0, reps: 8),
                    SetDraft(setNumber: 2, weightKg: 85.0, reps: 8)
                ]),
                LoggedExerciseDraft(name: "Barbell Bench Press", muscle: .chest, sets: [
                    SetDraft(setNumber: 1, weightKg: 70.0, reps: 8),
                    SetDraft(setNumber: 2, weightKg: 75.0, reps: 8)
                ]),
                LoggedExerciseDraft(name: "Lat Pulldown", muscle: .back, sets: [
                    SetDraft(setNumber: 1, weightKg: 55.0, reps: 10),
                    SetDraft(setNumber: 2, weightKg: 60.0, reps: 10)
                ])
            ]
        default:
            sessionTitle = "Custom Workout"
            if loggedExercises.isEmpty {
                loggedExercises = [
                    LoggedExerciseDraft(name: "Compound Exercise", muscle: .chest, sets: [
                        SetDraft(setNumber: 1, weightKg: 50.0, reps: 10),
                        SetDraft(setNumber: 2, weightKg: 50.0, reps: 10),
                        SetDraft(setNumber: 3, weightKg: 50.0, reps: 10)
                    ])
                ]
            }
        }
    }
    
    private func saveWorkoutLog() {
        let nonEmptyExercises = loggedExercises.filter { !$0.sets.isEmpty }
        guard !nonEmptyExercises.isEmpty else {
            AppFeedbackService.shared.showError("Add at least one set before saving.")
            return
        }
        
        let trimmedTitle = sessionTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalTitle = trimmedTitle.isEmpty ? "Workout Session" : trimmedTitle
        
        let session = WorkoutSession(
            name: finalTitle,
            date: targetDate,
            isCompleted: true,
            notes: "Logged session"
        )
        session.durationSeconds = durationMinutes * 60
        session.completedAt = targetDate
        
        for (exIndex, draft) in nonEmptyExercises.enumerated() {
            let matchedId = ExerciseCatalog.allExercises.first(where: {
                $0.name.localizedCaseInsensitiveCompare(draft.name) == .orderedSame
            })?.id ?? ""
            let log = ExerciseLog(
                exerciseId: matchedId,
                exerciseName: draft.name,
                primaryMuscle: draft.muscle,
                orderIndex: exIndex
            )
            for (setIndex, setDraft) in draft.sets.enumerated() {
                let setRecord = SetRecord(
                    setNumber: setIndex + 1,
                    weightKg: min(1000.0, max(0.0, setDraft.weightKg)),
                    reps: min(500, max(1, setDraft.reps)),
                    isCompleted: true
                )
                log.sets.append(setRecord)
            }
            session.exercises.append(log)
        }
        
        modelContext.insert(session)
        guard modelContext.safeSave(actionDescription: "saving logged workout") else { return }
        ActivityCoordinator.shared.endWorkoutLogging()
        HapticFeedbackManager.shared.success()
        dismiss()
    }
}
