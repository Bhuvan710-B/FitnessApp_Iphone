import SwiftUI
import SwiftData

public struct VoiceLoggingSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    
    @ObservedObject private var voiceService = VoiceLoggingService.shared
    @AppStorage("voiceAutoSaveEnabled") private var voiceAutoSaveEnabled: Bool = false
    
    @State private var showingHelp: Bool = false
    @State private var simulatorInputText: String = ""
    @State private var pulseWave: Bool = false
    
    // Editable review fields before saving
    @State private var editedExercise: String = "Barbell Bench Press"
    @State private var editedWeight: Double = 60.0
    @State private var editedReps: Int = 8
    @State private var editedWaterMl: Int = 500
    @State private var editedMealName: String = "Breakfast"
    @State private var editedCalories: Int = 240
    @State private var editedProtein: Double = 15.0
    @State private var editedCarbs: Double = 18.0
    @State private var editedFat: Double = 11.0
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: "#06070B").ignoresSafeArea()
                
                VStack(spacing: 0) {
                    ScrollView {
                        VStack(spacing: Spacing.lg) {
                            // Header Bar
                            HStack {
                                Button {
                                    showingHelp = true
                                } label: {
                                    HStack(spacing: 4) {
                                        Image(systemName: "questionmark.circle.fill")
                                        Text("What can I say?")
                                            .font(.system(size: 12, weight: .bold, design: .rounded))
                                    }
                                    .foregroundStyle(Color.white.opacity(0.7))
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color.white.opacity(0.08), in: Capsule())
                                }
                                
                                Spacer()
                                
                                // Auto-Save Toggle
                                Toggle(isOn: $voiceAutoSaveEnabled) {
                                    Text("Just save it")
                                        .font(.system(size: 12, weight: .bold, design: .rounded))
                                        .foregroundStyle(Color.white.opacity(0.8))
                                }
                                .toggleStyle(SwitchToggleStyle(tint: SectionTheme.workouts.accentColor))
                                .frame(maxWidth: 160)
                            }
                            .padding(.horizontal, Spacing.md)
                            .padding(.top, 8)
                            
                            // Ember Listening Reactive Stage
                            VStack(spacing: 12) {
                                ZStack {
                                    // Pulsing audio reaction waves around Ember
                                    if voiceService.isListening {
                                        Circle()
                                            .stroke(SectionTheme.workouts.accentColor.opacity(0.3), lineWidth: 2)
                                            .frame(width: pulseWave ? 140 : 80, height: pulseWave ? 140 : 80)
                                            .animation(.easeOut(duration: 1.0).repeatForever(autoreverses: false), value: pulseWave)
                                        
                                        Circle()
                                            .stroke(SectionTheme.hydration.accentColor.opacity(0.2), lineWidth: 2)
                                            .frame(width: pulseWave ? 180 : 100, height: pulseWave ? 180 : 100)
                                            .animation(.easeOut(duration: 1.4).repeatForever(autoreverses: false), value: pulseWave)
                                    }
                                    
                                    // Ember Avatar
                                    EmberView(
                                        stage: .blaze,
                                        mood: voiceService.isListening ? .hyped : .energized,
                                        event: voiceService.isListening ? .breathe : .idle,
                                        size: 84
                                    )
                                    .frame(width: 84, height: 84)
                                }
                                .frame(height: 120)
                                
                                // Status prompt in Ember's friendly voice
                                Text(statusPrompt)
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color.white)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, Spacing.lg)
                                
                                // Live Transcript
                                if !voiceService.liveTranscript.isEmpty {
                                    Text("\"\(voiceService.liveTranscript)\"")
                                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                                        .foregroundStyle(Color.white.opacity(0.9))
                                        .multilineTextAlignment(.center)
                                        .padding(.horizontal, Spacing.md)
                                        .padding(.vertical, 8)
                                        .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 12))
                                }
                            }
                            .padding(.vertical, Spacing.xs)
                            
                            // Parsed Result Card (Let user fix any part with a tap!)
                            if let result = voiceService.parsedResult {
                                parsedResultView(result)
                            }
                        }
                        .padding(.bottom, Spacing.md)
                    }
                    .scrollDismissesKeyboard(.immediately)
                    .scrollIndicators(.hidden)
                    
                    // Main Mic Control Button (Reachable thumb target)
                    Button {
                        hideKeyboard()
                        if voiceService.isListening {
                            voiceService.stopListening()
                            pulseWave = false
                            syncEditedFields(from: voiceService.parsedResult)
                            if voiceAutoSaveEnabled, let res = voiceService.parsedResult {
                                executeParsedResult(res, useEditedOverrides: false)
                            }
                        } else {
                            voiceService.startListening()
                            pulseWave = true
                        }
                    } label: {
                        HStack(spacing: 10) {
                            Image(systemName: voiceService.isListening ? "stop.circle.fill" : "mic.fill")
                                .font(.system(size: 20, weight: .black))
                            Text(voiceService.isListening ? "Done Speaking" : "Tap to Speak")
                                .font(.system(size: 17, weight: .black, design: .rounded))
                        }
                        .foregroundStyle(.black)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(
                            voiceService.isListening ? Color.red : SectionTheme.workouts.accentColor,
                            in: Capsule()
                        )
                        .shadow(color: SectionTheme.workouts.accentColor.opacity(0.4), radius: 12, y: 6)
                    }
                    .padding(.horizontal, Spacing.lg)
                    .padding(.top, Spacing.xs)
                    
                    // Simulator Quick Testing Bar
                    simulatorTestBar
                }
                .padding(.bottom, Spacing.sm)
            }
            .navigationTitle("Voice Logging")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Close") { dismiss() }
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        hideKeyboard()
                    }
                    .font(.system(size: 14, weight: .bold))
                }
            }
            .dismissKeyboardOnTap()
            .sheet(isPresented: $showingHelp) {
                VoiceHelpSheet()
            }
            .onAppear {
                let args = ProcessInfo.processInfo.arguments
                if args.contains("-testVoiceSimBench") {
                    voiceService.simulateVoiceInput(text: "Bench press, 60 kilos, 8 reps")
                } else if args.contains("-testVoiceSimWater") {
                    voiceService.simulateVoiceInput(text: "Drank 500 ml of water")
                } else if args.contains("-testVoiceSimFood") {
                    voiceService.simulateVoiceInput(text: "Had two eggs and toast")
                } else {
                    voiceService.startListening()
                }
                syncEditedFields(from: voiceService.parsedResult)
                pulseWave = voiceService.isListening
            }
            .onReceive(voiceService.$parsedResult) { newResult in
                syncEditedFields(from: newResult)
            }
            .onDisappear {
                voiceService.stopListening()
            }
        }
    }
    
    private var statusPrompt: String {
        if voiceService.isListening {
            return "Ember is listening... Speak your set, water, or meal."
        }
        if let result = voiceService.parsedResult {
            switch result {
            case .needsClarification(let prompt, _):
                return prompt
            case .unknown:
                return "Didn't quite understand that. You can edit below or try again."
            default:
                return "Here is what Ember heard. Tap any part to fix it."
            }
        }
        return "Tap the microphone below and speak naturally."
    }
    
    // MARK: - Parsed Result Editable Review Card
    @ViewBuilder
    private func parsedResultView(_ result: VoiceParsedResult) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            switch result {
            case .workoutSet(_, _, _, let isRepeat, let summary):
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Label(isRepeat ? "Repeat Set" : "Workout Set", systemImage: "flame.fill")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(SectionTheme.workouts.accentColor)
                        Spacer()
                        Text("Tap to edit")
                            .font(.system(size: 11, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.5))
                    }
                    
                    Text(summary)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.75))
                    
                    TextField("Exercise Name", text: $editedExercise)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                    
                    // Inline quick fix steppers
                    HStack(spacing: 8) {
                        HStack(spacing: 4) {
                            Text("\(formatWeight(editedWeight)) kg")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Stepper("", value: $editedWeight, in: 0...1000, step: 2.5)
                                .labelsHidden()
                        }
                        Spacer()
                        HStack(spacing: 4) {
                            Text("\(editedReps) reps")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Stepper("", value: $editedReps, in: 1...500, step: 1)
                                .labelsHidden()
                        }
                    }
                    
                    saveActionButton("Save Set") {
                        hideKeyboard()
                        executeParsedResult(result, useEditedOverrides: true)
                    }
                }
                
            case .water(_, let summary):
                VStack(alignment: .leading, spacing: 8) {
                    Label("Hydration", systemImage: "drop.fill")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(SectionTheme.hydration.accentColor)
                    
                    Text(summary)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    
                    HStack(spacing: 8) {
                        ForEach([250, 500, 750, 1000], id: \.self) { amount in
                            Button("\(amount) ml") {
                                editedWaterMl = amount
                                HapticFeedbackManager.shared.lightImpact()
                            }
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                            .foregroundStyle(editedWaterMl == amount ? .black : .white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(editedWaterMl == amount ? SectionTheme.hydration.accentColor : Color.white.opacity(0.08), in: Capsule())
                        }
                    }
                    
                    saveActionButton("Save \(editedWaterMl) ml Water") {
                        hideKeyboard()
                        executeParsedResult(result, useEditedOverrides: true)
                    }
                }
                
            case .meal(_, _, _, _, _, let summary):
                VStack(alignment: .leading, spacing: 10) {
                    Label("Fuel & Meal", systemImage: "leaf.fill")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(SectionTheme.nutrition.accentColor)
                    
                    Text(summary)
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.75))
                    
                    TextField("Meal Name", text: $editedMealName)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                    
                    HStack(spacing: 12) {
                        HStack(spacing: 4) {
                            Text("\(editedCalories) kcal")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(Color.yellow)
                            Stepper("", value: $editedCalories, in: 0...10000, step: 25)
                                .labelsHidden()
                        }
                        Spacer()
                        HStack(spacing: 4) {
                            Text("\(Int(editedProtein))g P")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(Color.red)
                            Stepper("", value: $editedProtein, in: 0...500, step: 5)
                                .labelsHidden()
                        }
                    }
                    
                    HStack(spacing: 8) {
                        Text("\(Int(editedCarbs))g Carbs")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.orange)
                        Text("•")
                            .foregroundStyle(Color.white.opacity(0.4))
                        Text("\(Int(editedFat))g Fat")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.purple)
                    }
                    
                    saveActionButton("Save Meal") {
                        hideKeyboard()
                        executeParsedResult(result, useEditedOverrides: true)
                    }
                }
                
            case .workoutAction(let act, let summary):
                VStack(alignment: .leading, spacing: 8) {
                    Label("Workout Command", systemImage: "bolt.fill")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.yellow)
                    Text(summary)
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    
                    saveActionButton("Confirm \(act.rawValue)") {
                        hideKeyboard()
                        executeParsedResult(result, useEditedOverrides: true)
                    }
                }
                
            case .undo(let summary):
                VStack(alignment: .leading, spacing: 8) {
                    Label("Undo Command", systemImage: "arrow.uturn.backward.circle.fill")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.orange)
                    Text(summary)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    
                    saveActionButton("Undo Now") {
                        hideKeyboard()
                        executeParsedResult(result, useEditedOverrides: true)
                    }
                }
                
            case .needsClarification(let prompt, _):
                VStack(alignment: .leading, spacing: 8) {
                    Text("💡 \(prompt)")
                        .font(.system(size: 13, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.yellow)
                }
                
            case .unknown(let transcript):
                VStack(alignment: .leading, spacing: 6) {
                    Text("Didn't catch that clearly: \"\(transcript)\"")
                        .font(.system(size: 13, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.8))
                    Text("Try saying: \"Bench press 60 kg 8 reps\" or \"Drank 500 ml water\"")
                        .font(.system(size: 11, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.5))
                }
            }
        }
        .padding(Spacing.md)
        .layeredGlass(accent: SectionTheme.workouts.accentColor)
        .padding(.horizontal, Spacing.md)
    }
    
    private func saveActionButton(_ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(SectionTheme.workouts.accentColor, in: Capsule())
        }
        .padding(.top, 4)
    }
    
    private func syncEditedFields(from result: VoiceParsedResult?) {
        guard let result else { return }
        switch result {
        case .workoutSet(let ex, let wt, let reps, let isRepeat, _):
            if isRepeat {
                let repeated = resolvedRepeatSet()
                editedExercise = repeated.exerciseName
                editedWeight = repeated.weightKg
                editedReps = repeated.reps
            } else {
                editedExercise = ex.isEmpty ? "Barbell Bench Press" : ex
                editedWeight = min(1000.0, max(0.0, wt))
                editedReps = min(500, max(1, reps))
            }
        case .water(let ml, _):
            editedWaterMl = max(25, min(5000, ml))
        case .meal(let name, let cal, let p, let c, let f, _):
            editedMealName = name.isEmpty ? "Quick Meal" : name
            editedCalories = max(0, min(10000, cal))
            editedProtein = max(0, min(500, p))
            editedCarbs = max(0, min(1000, c))
            editedFat = max(0, min(300, f))
        default:
            break
        }
    }
    
    private func resolvedRepeatSet() -> (exerciseName: String, weightKg: Double, reps: Int) {
        let descriptor = FetchDescriptor<WorkoutSession>(
            predicate: #Predicate<WorkoutSession> { $0.isCompleted },
            sortBy: [SortDescriptor(\.date, order: .reverse)]
        )
        if let sessions = try? modelContext.fetch(descriptor) {
            for session in sessions {
                let exercises = session.exercises.sorted { $0.orderIndex < $1.orderIndex }
                if let lastExercise = exercises.last {
                    let sets = lastExercise.sets.sorted { $0.setNumber < $1.setNumber }
                    if let targetSet = sets.last(where: { !$0.isWarmup }) ?? sets.last {
                        return (
                            exerciseName: lastExercise.exerciseName.isEmpty ? "Barbell Bench Press" : lastExercise.exerciseName,
                            weightKg: min(1000.0, max(0.0, targetSet.weightKg)),
                            reps: min(500, max(1, targetSet.reps))
                        )
                    }
                }
            }
        }
        return ("Barbell Bench Press", 60.0, 8)
    }
    
    private func inferredMuscle(for exerciseName: String) -> MuscleGroup {
        if let catalogMatch = ExerciseCatalog.allExercises.first(where: {
            $0.name.localizedCaseInsensitiveCompare(exerciseName) == .orderedSame
        }) {
            return catalogMatch.primaryMuscle
        }
        let lower = exerciseName.lowercased()
        if lower.contains("bench") || lower.contains("chest") || lower.contains("push") || lower.contains("fly") {
            return .chest
        }
        if lower.contains("row") || lower.contains("pull") || lower.contains("deadlift") || lower.contains("lat") {
            return .back
        }
        if lower.contains("squat") || lower.contains("leg") || lower.contains("lunge") || lower.contains("calf") {
            return .legs
        }
        if lower.contains("shoulder") || lower.contains("overhead") || lower.contains("lateral") {
            return .shoulders
        }
        if lower.contains("curl") || lower.contains("bicep") {
            return .biceps
        }
        if lower.contains("tricep") || lower.contains("dip") || lower.contains("skull") {
            return .triceps
        }
        if lower.contains("hip") || lower.contains("glute") {
            return .glutes
        }
        if lower.contains("plank") || lower.contains("ab") || lower.contains("crunch") {
            return .core
        }
        return .chest
    }
    
    private func formatWeight(_ weight: Double) -> String {
        if weight.rounded() == weight {
            return "\(Int(weight))"
        }
        return String(format: "%g", weight)
    }
    
    // MARK: - Action Execution & Saving
    private func executeParsedResult(_ result: VoiceParsedResult, useEditedOverrides: Bool = true) {
        switch result {
        case .water(let amount, _):
            let chosen = useEditedOverrides ? editedWaterMl : amount
            let clamped = max(25, min(5000, chosen))
            HydrationSyncService.shared.logWater(amount: clamped, in: modelContext)
            HapticFeedbackManager.shared.success()
            dismiss()
            
        case .workoutSet(let ex, let wt, let reps, let isRepeat, _):
            let repeated = isRepeat ? resolvedRepeatSet() : nil
            let rawExerciseName: String
            let rawWeight: Double
            let rawReps: Int
            if useEditedOverrides {
                rawExerciseName = editedExercise.trimmingCharacters(in: .whitespacesAndNewlines)
                rawWeight = editedWeight
                rawReps = editedReps
            } else if let repeated {
                rawExerciseName = repeated.exerciseName
                rawWeight = repeated.weightKg
                rawReps = repeated.reps
            } else {
                rawExerciseName = ex.trimmingCharacters(in: .whitespacesAndNewlines)
                rawWeight = wt
                rawReps = reps
            }
            
            let exerciseName = rawExerciseName.isEmpty ? "Barbell Bench Press" : rawExerciseName
            let weight = min(1000.0, max(0.0, rawWeight))
            let repsCount = min(500, max(1, rawReps))
            let muscle = inferredMuscle(for: exerciseName)
            
            let context = modelContext
            let setRecord = SetRecord(setNumber: 1, weightKg: weight, reps: repsCount, isCompleted: true)
            let log = ExerciseLog(exerciseName: exerciseName, primaryMuscle: muscle)
            log.sets.append(setRecord)
            
            let session = WorkoutSession(name: "\(exerciseName) Session", date: Date(), isCompleted: true)
            session.exercises.append(log)
            modelContext.insert(session)
            if modelContext.safeSave(actionDescription: "logging workout set") {
                AppFeedbackService.shared.showUndo("Voice logged \(exerciseName): \(formatWeight(weight))kg × \(repsCount)") {
                    context.delete(session)
                    _ = context.safeSave(actionDescription: "undoing workout set")
                }
                dismiss()
            }
            
        case .meal(let name, let cal, let p, let c, let f, _):
            let context = modelContext
            let rawName = useEditedOverrides ? editedMealName : name
            let finalName = rawName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Quick Meal" : rawName.trimmingCharacters(in: .whitespacesAndNewlines)
            let finalCal = max(0, min(10000, useEditedOverrides ? editedCalories : cal))
            let finalP = max(0, min(500, useEditedOverrides ? editedProtein : p))
            let finalC = max(0, min(1000, useEditedOverrides ? editedCarbs : c))
            let finalF = max(0, min(300, useEditedOverrides ? editedFat : f))
            
            let meal = FoodLog(name: finalName, calories: finalCal, proteinGrams: finalP, carbsGrams: finalC, fatGrams: finalF)
            modelContext.insert(meal)
            if modelContext.safeSave(actionDescription: "logging meal") {
                AppFeedbackService.shared.showUndo("Voice logged '\(finalName)'") {
                    context.delete(meal)
                    _ = context.safeSave(actionDescription: "undoing meal")
                }
                dismiss()
            }
            
        case .workoutAction(let act, _):
            switch act {
            case .start:
                ActivityCoordinator.shared.startWorkout(exerciseName: "Barbell Bench Press", currentSet: 1, totalSets: 4, weightKg: 80, reps: 8)
                AppFeedbackService.shared.showSuccess("Started Live Workout")
            case .end:
                ActivityCoordinator.shared.endWorkout()
                AppFeedbackService.shared.showSuccess("Ended Live Workout")
            case .skipRest:
                Task {
                    try? await SkipRestIntent().perform()
                }
                AppFeedbackService.shared.showSuccess("Rest Skipped")
            }
            dismiss()
            
        case .undo:
            AppFeedbackService.shared.performUndo()
            dismiss()
            
        default:
            break
        }
    }
    
    // MARK: - Simulator Test Bar
    private var simulatorTestBar: some View {
        VStack(spacing: 6) {
            Text("Simulator Voice Testing (Tap to simulate speech):")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.6))
            
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 6) {
                    simTestChip("Bench press, 60 kilos, 8 reps")
                    simTestChip("Drank 500 ml of water")
                    simTestChip("Had two eggs and toast")
                    simTestChip("Same again")
                    simTestChip("Start workout")
                    simTestChip("End workout")
                    simTestChip("Undo")
                }
                .padding(.horizontal, Spacing.md)
            }
            
            // Custom typed sentence field
            HStack(spacing: 8) {
                TextField("Type what you would say...", text: $simulatorInputText)
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(.white)
                    .submitLabel(.send)
                    .onSubmit {
                        triggerSimulatorText()
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))
                
                Button("Simulate") {
                    triggerSimulatorText()
                }
                .font(.system(size: 12, weight: .bold, design: .rounded))
                .foregroundStyle(.black)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(SectionTheme.workouts.accentColor, in: RoundedRectangle(cornerRadius: 8))
            }
            .padding(.horizontal, Spacing.md)
        }
        .padding(.top, 4)
    }
    
    private func triggerSimulatorText() {
        let trimmed = simulatorInputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        hideKeyboard()
        voiceService.simulateVoiceInput(text: trimmed)
        simulatorInputText = ""
    }
    
    private func simTestChip(_ text: String) -> some View {
        Button(text) {
            hideKeyboard()
            voiceService.simulateVoiceInput(text: text)
        }
        .font(.system(size: 11, weight: .semibold, design: .rounded))
        .foregroundStyle(.white)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Color.white.opacity(0.12), in: Capsule())
    }
}
