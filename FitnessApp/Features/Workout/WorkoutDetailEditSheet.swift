import SwiftUI
import SwiftData

public struct WorkoutDetailEditSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable var session: WorkoutSession
    
    private struct PlateTarget: Identifiable {
        let id = UUID()
        let setRecord: SetRecord
        let initialWeight: Double
    }
    
    @State private var showingDeleteAlert: Bool = false
    @State private var plateTarget: PlateTarget? = nil
    
    public init(session: WorkoutSession) {
        self.session = session
    }
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: "#06070B").ignoresSafeArea()
                
                ScrollView {
                    VStack(alignment: .leading, spacing: Spacing.lg) {
                        // Enhanced Workout Summary Card (Part 3)
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                TextField("Workout Name", text: $session.name)
                                    .font(.system(size: 22, weight: .black, design: .rounded))
                                    .foregroundStyle(.white)
                                Spacer()
                                Image(systemName: "flame.fill")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(SectionTheme.workouts.accentColor)
                            }
                            
                            HStack(spacing: 8) {
                                Label(session.date.formatted(date: .abbreviated, time: .shortened), systemImage: "calendar")
                                    .font(.system(size: 11, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.6))
                                Spacer()
                                Text("COMPLETED")
                                    .font(.system(size: 10, weight: .black, design: .rounded))
                                    .foregroundStyle(Color.green)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Color.green.opacity(0.15), in: Capsule())
                            }
                            
                            Divider().opacity(0.15)
                            
                            HStack(spacing: 12) {
                                summaryMetricBadge(
                                    title: "Total Volume",
                                    value: "\(Int(session.totalVolumeKg)) kg",
                                    icon: "scalemass.fill",
                                    tint: SectionTheme.workouts.accentColor
                                )
                                summaryMetricBadge(
                                    title: "Working Sets",
                                    value: "\(session.exercises.reduce(0) { $0 + $1.sets.count }) sets",
                                    icon: "checkmark.circle.fill",
                                    tint: Color.green
                                )
                                summaryMetricBadge(
                                    title: "Duration",
                                    value: "\(max(1, session.durationSeconds / 60)) min",
                                    icon: "clock.fill",
                                    tint: Color.cyan
                                )
                            }
                        }
                        .padding(Spacing.md)
                        .layeredGlass(accent: SectionTheme.workouts.accentColor)
                        
                        // Exercises & Sets
                        ForEach(session.exercises.sorted(by: { $0.orderIndex < $1.orderIndex })) { exLog in
                            exerciseCard(exLog)
                        }
                        
                        // Delete Workout Button
                        Button(role: .destructive) {
                            showingDeleteAlert = true
                        } label: {
                            HStack {
                                Spacer()
                                Image(systemName: "trash.fill")
                                Text("Delete Workout")
                                    .font(.system(size: 15, weight: .bold, design: .rounded))
                                Spacer()
                            }
                            .foregroundStyle(Color.red)
                            .padding(.vertical, 14)
                            .background(Color.red.opacity(0.12), in: RoundedRectangle(cornerRadius: CornerRadius.md))
                            .overlay(RoundedRectangle(cornerRadius: CornerRadius.md).stroke(Color.red.opacity(0.3), lineWidth: 1))
                        }
                        .padding(.top, 12)
                    }
                    .padding(Spacing.md)
                }
                .scrollDismissesKeyboard(.immediately)
            }
            .dismissKeyboardOnTap()
            .navigationTitle("Workout Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        hideKeyboard()
                        DispatchQueue.main.async {
                            let trimmedName = session.name.trimmingCharacters(in: .whitespacesAndNewlines)
                            session.name = trimmedName.isEmpty ? "Workout Session" : trimmedName
                            if modelContext.safeSave(actionDescription: "updating workout") {
                                HapticFeedbackManager.shared.success()
                                dismiss()
                            }
                        }
                    }
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(SectionTheme.workouts.accentColor)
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
                "Delete this workout?",
                isPresented: $showingDeleteAlert,
                titleVisibility: .visible
            ) {
                Button("Delete Workout", role: .destructive) {
                    deleteWorkoutWithUndo()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This will remove this session from your history and recalculate your volume stats.")
            }
            .sheet(item: $plateTarget) { target in
                PlateHelperSheet(initialWeight: target.initialWeight) { newWeight in
                    target.setRecord.weightKg = newWeight
                    _ = modelContext.safeSave(actionDescription: "updating set weight")
                }
                .id(target.id)
            }
        }
    }
    
    private func exerciseCard(_ exLog: ExerciseLog) -> some View {
        let sortedSets = exLog.sets.sorted { $0.setNumber < $1.setNumber }
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(exLog.exerciseName)
                    .font(.system(size: 16, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Spacer()
                Text("\(sortedSets.count) sets")
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.6))
            }
            
            // Sets Table
            VStack(spacing: 6) {
                ForEach(sortedSets) { setRec in
                    setEditRow(exLog: exLog, setRec: setRec)
                }
            }
            
            // Add Set button
            Button {
                let lastWeight = sortedSets.last?.weightKg ?? 20.0
                let lastReps = sortedSets.last?.reps ?? 10
                let newSet = SetRecord(setNumber: (sortedSets.last?.setNumber ?? 0) + 1, weightKg: lastWeight, reps: lastReps, isCompleted: true)
                exLog.sets.append(newSet)
                _ = modelContext.safeSave(actionDescription: "adding set")
                HapticFeedbackManager.shared.lightImpact()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "plus.circle.fill")
                    Text("Add Set (copies last weight)")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                }
                .foregroundStyle(SectionTheme.workouts.accentColor)
                .padding(.vertical, 6)
            }
        }
        .padding(Spacing.md)
        .layeredGlass(accent: SectionTheme.workouts.accentColor)
    }
    
    private func setEditRow(exLog: ExerciseLog, setRec: SetRecord) -> some View {
        HStack(spacing: 8) {
            // Set number badge
            Text("\(setRec.setNumber)")
                .font(.system(size: 12, weight: .black, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.8))
                .frame(width: 22)
            
            // Weight TextField with clamping
            HStack(spacing: 2) {
                TextField("0", value: Bindable(setRec).weightKg, format: .number)
                    .keyboardType(.decimalPad)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .frame(width: 52)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 6))
                    .onChange(of: setRec.weightKg) { _, newVal in
                        if newVal < 0 { setRec.weightKg = 0 }
                        else if newVal > 1000 { setRec.weightKg = 1000 }
                    }
                Text("kg")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.5))
            }
            
            // Plate Helper Button for this set
            Button {
                hideKeyboard()
                plateTarget = PlateTarget(setRecord: setRec, initialWeight: setRec.weightKg)
            } label: {
                Image(systemName: "circle.grid.2x1.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(SectionTheme.workouts.accentColor)
                    .padding(4)
                    .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 4))
            }
            .accessibilityLabel("Plate helper for \(Int(setRec.weightKg)) kg")
            
            // Reps Stepper
            HStack(spacing: 2) {
                Button {
                    if setRec.reps > 1 {
                        setRec.reps -= 1
                    }
                } label: {
                    Image(systemName: "minus")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(Color.white.opacity(0.7))
                        .frame(width: 20, height: 26)
                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 4))
                }
                
                Text("\(setRec.reps)")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .frame(width: 26)
                
                Button {
                    if setRec.reps < 500 {
                        setRec.reps += 1
                    }
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(Color.white.opacity(0.7))
                        .frame(width: 20, height: 26)
                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 4))
                }
                Text("reps")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.5))
            }
            
            Spacer()
            
            // Delete set button
            Button {
                if let idx = exLog.sets.firstIndex(where: { $0.id == setRec.id }) {
                    exLog.sets.remove(at: idx)
                    modelContext.delete(setRec)
                    let remaining = exLog.sets.sorted { $0.setNumber < $1.setNumber }
                    for (i, s) in remaining.enumerated() {
                        s.setNumber = i + 1
                    }
                    _ = modelContext.safeSave(actionDescription: "deleting set")
                }
            } label: {
                Image(systemName: "xmark.circle")
                    .font(.system(size: 14))
                    .foregroundStyle(Color.white.opacity(0.35))
            }
            .accessibilityLabel("Delete set \(setRec.setNumber)")
        }
        .padding(.vertical, 4)
    }
    
    private func deleteWorkoutWithUndo() {
        let context = modelContext
        let name = session.name
        let date = session.date
        let notes = session.notes
        let duration = session.durationSeconds
        var exercisesData: [(id: String, name: String, muscle: MuscleGroup, orderIndex: Int, sets: [(num: Int, wt: Double, reps: Int, rest: Int, warmup: Bool)])] = []
        
        for ex in session.exercises.sorted(by: { $0.orderIndex < $1.orderIndex }) {
            let setsData = ex.sets.sorted { $0.setNumber < $1.setNumber }.map { ($0.setNumber, $0.weightKg, $0.reps, $0.restSeconds, $0.isWarmup) }
            exercisesData.append((ex.exerciseId, ex.exerciseName, ex.primaryMuscle, ex.orderIndex, setsData))
        }
        
        modelContext.delete(session)
        guard modelContext.safeSave(actionDescription: "deleting workout") else { return }
        dismiss()
        
        AppFeedbackService.shared.showUndo("Deleted '\(name)'") {
            let restoredSession = WorkoutSession(name: name, date: date, isCompleted: true, notes: notes)
            restoredSession.durationSeconds = duration
            restoredSession.completedAt = date
            for exData in exercisesData {
                let restoredEx = ExerciseLog(
                    exerciseId: exData.id,
                    exerciseName: exData.name,
                    primaryMuscle: exData.muscle,
                    orderIndex: exData.orderIndex
                )
                for sData in exData.sets {
                    restoredEx.sets.append(SetRecord(setNumber: sData.num, weightKg: sData.wt, reps: sData.reps, isCompleted: true, isWarmup: sData.warmup, restSeconds: sData.rest))
                }
                restoredSession.exercises.append(restoredEx)
            }
            context.insert(restoredSession)
            _ = context.safeSave(actionDescription: "restoring deleted workout")
        }
    }
    
    private func summaryMetricBadge(title: String, value: String, icon: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 10, weight: .bold))
                Text(title)
                    .font(.system(size: 10, weight: .medium, design: .rounded))
            }
            .foregroundStyle(tint)
            
            Text(value)
                .font(.system(size: 14, weight: .black, design: .monospaced))
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(10)
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
    }
}
