import SwiftUI
import SwiftData

public struct StartLiveWorkoutSheet: View {
    @Environment(\.dismiss) private var dismiss
    public var onStart: (String, MuscleGroup, Double, Int, Int) -> Void // (name, muscle, weight, reps, sets)
    
    @State private var selectedMuscle: MuscleGroup = .chest
    @State private var selectedExerciseName: String = "Barbell Bench Press"
    @State private var customExerciseName: String = ""
    @State private var weightKg: Double = 60.0
    @State private var targetReps: Int = 10
    @State private var targetSets: Int = 3
    @State private var isCustom: Bool = false
    
    private let commonExercises: [(name: String, muscle: MuscleGroup, defaultWeight: Double)] = [
        ("Barbell Bench Press", .chest, 60.0),
        ("Incline DB Press", .chest, 22.0),
        ("Barbell Squat", .legs, 80.0),
        ("Leg Press", .legs, 140.0),
        ("Barbell Deadlift", .back, 100.0),
        ("Lat Pulldown", .back, 55.0),
        ("Overhead Shoulder Press", .shoulders, 40.0),
        ("Dumbbell Lateral Raise", .shoulders, 10.0),
        ("Barbell Bicep Curl", .biceps, 25.0),
        ("Tricep Rope Pushdown", .triceps, 25.0),
        ("Hanging Leg Raise", .core, 0.0),
        ("Barbell Hip Thrust", .glutes, 80.0)
    ]
    
    private var filteredExercises: [(name: String, muscle: MuscleGroup, defaultWeight: Double)] {
        commonExercises.filter { $0.muscle == selectedMuscle }
    }
    
    public init(onStart: @escaping (String, MuscleGroup, Double, Int, Int) -> Void) {
        self.onStart = onStart
    }
    
    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.lg) {
                    // Header Guidance
                    VStack(spacing: 4) {
                        Text("What exercise are you starting with?")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("The workout timer and tracker begin once you add your first exercise.")
                            .font(.system(size: 12, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.65))
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, Spacing.xs)
                    
                    // Muscle Selector Pills
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text("TARGET MUSCLE GROUP")
                            .font(.system(size: 10, weight: .black, design: .rounded))
                            .tracking(1.2)
                            .foregroundStyle(SectionTheme.workouts.accentColor)
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(MuscleGroup.allCases) { muscle in
                                    let isSelected = selectedMuscle == muscle && !isCustom
                                    Button {
                                        withAnimation(.spring(response: 0.3)) {
                                            selectedMuscle = muscle
                                            isCustom = false
                                            if let first = commonExercises.first(where: { $0.muscle == muscle }) {
                                                selectedExerciseName = first.name
                                                weightKg = first.defaultWeight
                                            }
                                        }
                                    } label: {
                                        Text(muscle.rawValue)
                                            .font(.system(size: 12, weight: isSelected ? .bold : .medium, design: .rounded))
                                            .foregroundStyle(isSelected ? .black : .white)
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 7)
                                            .background(
                                                Capsule().fill(isSelected ? SectionTheme.workouts.accentColor : Color.white.opacity(0.06))
                                            )
                                    }
                                }
                            }
                        }
                    }
                    
                    // Popular Movements for Chosen Muscle
                    VStack(alignment: .leading, spacing: Spacing.xs) {
                        Text("SELECT MOVEMENT")
                            .font(.system(size: 10, weight: .black, design: .rounded))
                            .tracking(1.2)
                            .foregroundStyle(Color.white.opacity(0.6))
                        
                        VStack(spacing: 8) {
                            ForEach(filteredExercises, id: \.name) { item in
                                let isSelected = selectedExerciseName == item.name && !isCustom
                                Button {
                                    withAnimation(.spring(response: 0.25)) {
                                        selectedExerciseName = item.name
                                        weightKg = item.defaultWeight
                                        isCustom = false
                                    }
                                } label: {
                                    HStack {
                                        Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                            .foregroundStyle(isSelected ? SectionTheme.workouts.accentColor : Color.white.opacity(0.3))
                                        Text(item.name)
                                            .font(.system(size: 14, weight: isSelected ? .bold : .medium, design: .rounded))
                                            .foregroundStyle(.white)
                                        Spacer()
                                        Text("~ \(formatWeight(item.defaultWeight)) kg")
                                            .font(.system(size: 11, design: .monospaced))
                                            .foregroundStyle(Color.white.opacity(0.5))
                                    }
                                    .padding(12)
                                    .background(
                                        RoundedRectangle(cornerRadius: 12)
                                            .fill(isSelected ? SectionTheme.workouts.accentColor.opacity(0.18) : Color.white.opacity(0.04))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(isSelected ? SectionTheme.workouts.accentColor.opacity(0.5) : Color.white.opacity(0.06), lineWidth: 1)
                                    )
                                }
                            }
                        }
                    }
                    
                    // Custom Exercise Input Option
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("OR ENTER CUSTOM MOVEMENT")
                                .font(.system(size: 10, weight: .black, design: .rounded))
                                .tracking(1.2)
                                .foregroundStyle(Color.white.opacity(0.6))
                            Spacer()
                        }
                        
                        TextField("e.g. Bulgarian Split Squats", text: $customExerciseName)
                            .font(.system(size: 14, weight: .medium, design: .rounded))
                            .padding(12)
                            .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
                            .onChange(of: customExerciseName) { _, newValue in
                                if !newValue.isEmpty {
                                    isCustom = true
                                }
                            }
                    }
                    
                    // Starting Weight, Reps & Sets Steppers
                    VStack(alignment: .leading, spacing: Spacing.sm) {
                        Text("STARTING PARAMETERS")
                            .font(.system(size: 10, weight: .black, design: .rounded))
                            .tracking(1.2)
                            .foregroundStyle(SectionTheme.workouts.accentColor)
                        
                        HStack(spacing: 12) {
                            // Weight stepper
                            VStack(spacing: 4) {
                                Text("WEIGHT")
                                    .font(.system(size: 9, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.5))
                                HStack(spacing: 4) {
                                    TextField("0", value: $weightKg, format: .number)
                                        .keyboardType(.decimalPad)
                                        .font(.system(size: 15, weight: .bold, design: .rounded))
                                        .multilineTextAlignment(.center)
                                        .frame(width: 44)
                                        .onChange(of: weightKg) { _, newVal in
                                            if newVal < 0 { weightKg = 0 }
                                            else if newVal > 1000 { weightKg = 1000 }
                                        }
                                    Text("kg")
                                        .font(.system(size: 10, weight: .bold, design: .rounded))
                                        .foregroundStyle(Color.white.opacity(0.5))
                                }
                                HStack(spacing: 6) {
                                    Button("-5") { weightKg = max(0, weightKg - 5) }
                                        .font(.system(size: 10, weight: .bold))
                                        .frame(width: 28, height: 22)
                                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 4))
                                    Button("+5") { weightKg = min(1000, weightKg + 5) }
                                        .font(.system(size: 10, weight: .bold))
                                        .frame(width: 28, height: 22)
                                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 4))
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(10)
                            .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 12))
                            
                            // Reps stepper
                            VStack(spacing: 4) {
                                Text("REPS")
                                    .font(.system(size: 9, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.5))
                                Text("\(targetReps)")
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                HStack(spacing: 6) {
                                    Button("-1") { targetReps = max(1, targetReps - 1) }
                                        .font(.system(size: 10, weight: .bold))
                                        .frame(width: 28, height: 22)
                                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 4))
                                    Button("+1") { targetReps = min(500, targetReps + 1) }
                                        .font(.system(size: 10, weight: .bold))
                                        .frame(width: 28, height: 22)
                                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 4))
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(10)
                            .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 12))
                            
                            // Sets stepper
                            VStack(spacing: 4) {
                                Text("SETS")
                                    .font(.system(size: 9, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.5))
                                Text("\(targetSets)")
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                HStack(spacing: 6) {
                                    Button("-1") { targetSets = max(1, targetSets - 1) }
                                        .font(.system(size: 10, weight: .bold))
                                        .frame(width: 28, height: 22)
                                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 4))
                                    Button("+1") { targetSets = min(30, targetSets + 1) }
                                        .font(.system(size: 10, weight: .bold))
                                        .frame(width: 28, height: 22)
                                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 4))
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(10)
                            .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 12))
                        }
                    }
                    .padding(Spacing.md)
                    .layeredGlass(accent: SectionTheme.workouts.accentColor, cornerRadius: CornerRadius.md)
                    
                    // Begin Workout CTA Button
                    Button {
                        let finalName = isCustom && !customExerciseName.trimmingCharacters(in: .whitespaces).isEmpty
                            ? customExerciseName.trimmingCharacters(in: .whitespaces)
                            : selectedExerciseName
                        onStart(finalName, selectedMuscle, weightKg, targetReps, targetSets)
                        dismiss()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "bolt.fill")
                                .font(.system(size: 16, weight: .bold))
                            Text("Begin Live Workout ⚡️")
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
            .dismissKeyboardOnTap()
            .navigationTitle("Live Workout Starter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        hideKeyboard()
                    }
                    .font(.system(size: 14, weight: .bold))
                }
            }
        }
    }
    
    private func formatWeight(_ weight: Double) -> String {
        if weight.rounded() == weight {
            return "\(Int(weight))"
        }
        return String(format: "%g", weight)
    }
}

