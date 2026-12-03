import SwiftUI
import ActivityKit
import UserNotifications
import SwiftData

// MARK: - Onboarding Sheet (First-Launch Only)
@MainActor
public struct OnboardingSheet: View {

    // MARK: - Environment
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var userProfiles: [UserProfile]

    // MARK: - App Storage
    @AppStorage("hasOnboarded") private var hasOnboarded: Bool = false
    @AppStorage("emberPersonalityTone") private var emberPersonalityTone: String = "Encouraging"
    @AppStorage("workoutTargetDaysPerWeek") private var targetDaysPerWeek: Int = 4
    @AppStorage("weightUnit") private var weightUnit: String = "kg"
    @AppStorage("waterUnit") private var waterUnit: String = "ml"
    @AppStorage("preferredTrainingSplit") private var preferredSplitRaw: String = "Upper / Lower"
    @AppStorage("preferredEquipmentLevel") private var preferredEquipmentRaw: String = "Full Gym"
    @AppStorage("primaryFitnessGoal") private var primaryGoalRaw: String = "Build Muscle"
    @AppStorage("todaySteps") private var storedTodaySteps: Int = 4250

    // MARK: - Onboarding Navigation State
    @State private var currentStep: Int = 0
    @State private var showSkipAlert: Bool = false

    // MARK: - Step 1: Welcome & Name
    @State private var userName: String = ""
    @State private var selectedPersonality: PersonalityTone = .encouraging

    // MARK: - Step 2: Primary Goal
    @State private var selectedGoal: FitnessGoal = .buildMuscle

    // MARK: - Step 3: Units & Body Metrics
    @State private var selectedUnitSystem: UnitSystem = .metric
    @State private var biologicalSex: String = "male"
    @State private var age: Int = 26
    @State private var heightCm: Double = 178
    @State private var currentWeightKg: Double = 75
    @State private var activityLevel: ActivityLevel = .moderatelyActive

    // MARK: - Step 4: Training Routine
    @State private var daysPerWeek: Int = 4
    @State private var selectedSplit: TrainingSplit = .upperLower
    @State private var equipmentLevel: EquipmentLevel = .fullGym

    // MARK: - Step 5: Personalized Plan (Calculated & Fine-Tunable)
    @State private var dailyCalorieTarget: Int = 2400
    @State private var dailyProteinGrams: Double = 160
    @State private var dailyCarbsGrams: Double = 250
    @State private var dailyFatGrams: Double = 70
    @State private var dailyWaterTargetMl: Int = 3000

    // MARK: - Step 6: Permissions
    @State private var notificationAuthorized: Bool = false
    @State private var liveActivitiesEnabled: Bool = true
    @State private var voiceLoggingEnabled: Bool = true

    private let totalSteps = 6

    // MARK: - Supporting Enums
    public enum UnitSystem: String, CaseIterable, Identifiable {
        case metric = "Metric (kg / cm)"
        case imperial = "Imperial (lbs / ft-in)"

        public var id: String { rawValue }
    }

    public enum FitnessGoal: String, CaseIterable, Identifiable {
        case buildMuscle = "Build Muscle"
        case loseFat = "Lose Fat"
        case recompTone = "Recomp & Tone"
        case strengthPerformance = "Strength & Performance"
        case generalHealth = "General Health"

        public var id: String { rawValue }

        public var icon: String {
            switch self {
            case .buildMuscle: return "dumbbell.fill"
            case .loseFat: return "flame.fill"
            case .recompTone: return "arrow.triangle.2.circlepath"
            case .strengthPerformance: return "bolt.fill"
            case .generalHealth: return "heart.fill"
            }
        }

        public var subtitle: String {
            switch self {
            case .buildMuscle: return "Lean surplus + high protein for growth"
            case .loseFat: return "Sustainable deficit + muscle retention"
            case .recompTone: return "Maintenance calories + body recomposition"
            case .strengthPerformance: return "Fuel heavy lifts & peak recovery"
            case .generalHealth: return "Balanced daily movement & hydration"
            }
        }
    }

    public enum ActivityLevel: String, CaseIterable, Identifiable {
        case sedentary = "Sedentary"
        case lightlyActive = "Lightly Active"
        case moderatelyActive = "Moderately Active"
        case veryActive = "Very Active"

        public var id: String { rawValue }

        public var description: String {
            switch self {
            case .sedentary: return "Desk job, minimal daily movement"
            case .lightlyActive: return "Light walking or 1–2 workouts/wk"
            case .moderatelyActive: return "Active lifestyle, 3–5 workouts/wk"
            case .veryActive: return "Hard training 6–7x/week"
            }
        }

        public var icon: String {
            switch self {
            case .sedentary: return "chair.lounge.fill"
            case .lightlyActive: return "figure.walk"
            case .moderatelyActive: return "figure.run"
            case .veryActive: return "flame.fill"
            }
        }
    }

    public enum TrainingSplit: String, CaseIterable, Identifiable {
        case pushPullLegs = "Push / Pull / Legs"
        case upperLower = "Upper / Lower"
        case fullBody = "Full Body"
        case custom = "Custom / Flexible"

        public var id: String { rawValue }

        public var subtitle: String {
            switch self {
            case .pushPullLegs: return "Targeted muscle days for high volume"
            case .upperLower: return "Balanced 4-day strength & hypertrophy"
            case .fullBody: return "Efficient sessions hitting every muscle"
            case .custom: return "Mix and match lifts on your schedule"
            }
        }

        public var icon: String {
            switch self {
            case .pushPullLegs: return "arrow.left.arrow.right"
            case .upperLower: return "arrow.up.arrow.down"
            case .fullBody: return "figure.strengthtraining.traditional"
            case .custom: return "square.grid.2x2.fill"
            }
        }
    }

    public enum EquipmentLevel: String, CaseIterable, Identifiable {
        case fullGym = "Full Gym"
        case dumbbells = "Dumbbells / Home"
        case bodyweight = "Bodyweight"

        public var id: String { rawValue }

        public var icon: String {
            switch self {
            case .fullGym: return "dumbbell.fill"
            case .dumbbells: return "figure.strengthtraining.functional"
            case .bodyweight: return "figure.core.training"
            }
        }
    }

    public init() {}

    private var profile: UserProfile {
        userProfiles.first ?? UserProfile()
    }

    public var body: some View {
        ZStack {
            Color(red: 0.06, green: 0.06, blue: 0.09)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                topNavigationBar

                TabView(selection: $currentStep) {
                    stepWelcomeAndName.tag(0)
                    stepPrimaryGoal.tag(1)
                    stepUnitsAndMetrics.tag(2)
                    stepTrainingRoutine.tag(3)
                    stepPersonalizedPlan.tag(4)
                    stepPermissions.tag(5)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: currentStep)

                bottomButton
            }
        }
        .dismissKeyboardOnTap()
        .onAppear {
            if let existing = userProfiles.first {
                userName = existing.name == "Athlete" ? "" : existing.name
                age = existing.age
                heightCm = existing.heightCm
                currentWeightKg = existing.weightKg
                biologicalSex = existing.biologicalSex ?? "male"
                dailyCalorieTarget = existing.dailyCalorieTarget
                dailyWaterTargetMl = existing.dailyWaterTargetMl
                dailyProteinGrams = existing.dailyProteinTargetGrams
                dailyCarbsGrams = existing.dailyCarbsTargetGrams
                dailyFatGrams = existing.dailyFatTargetGrams
            }
            if let tone = PersonalityTone(rawValue: emberPersonalityTone) {
                selectedPersonality = tone
            }
            daysPerWeek = targetDaysPerWeek
            selectedUnitSystem = weightUnit == "lbs" ? .imperial : .metric

            let args = ProcessInfo.processInfo.arguments
            if args.contains("-testOnboardingStep2") { currentStep = 1 }
            else if args.contains("-testOnboardingStep3") { currentStep = 2 }
            else if args.contains("-testOnboardingStep4") { currentStep = 3 }
            else if args.contains("-testOnboardingStep5") {
                recalculateTargets()
                currentStep = 4
            } else if args.contains("-testOnboardingStep6") {
                currentStep = 5
            }
        }
        .alert("Skip Setup?", isPresented: $showSkipAlert) {
            Button("Skip for Now", role: .destructive) { completeOnboarding() }
            Button("Keep Going", role: .cancel) { }
        } message: {
            Text("We'll start you with balanced defaults. You can personalize everything anytime in Settings.")
        }
    }

    // MARK: - Top Navigation Bar
    private var topNavigationBar: some View {
        VStack(spacing: 12) {
            HStack {
                if currentStep > 0 {
                    Button {
                        hideKeyboard()
                        withAnimation(.spring()) {
                            currentStep -= 1
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                            Text("Back")
                        }
                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.75))
                    }
                } else {
                    Spacer().frame(width: 56)
                }

                Spacer()

                Text("Step \(currentStep + 1) of \(totalSteps)")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.55))

                Spacer()

                Button("Skip") {
                    hideKeyboard()
                    showSkipAlert = true
                }
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(SectionTheme.today.accentColor)
                .frame(width: 56, alignment: .trailing)
            }

            // Segmented Progress Bar
            HStack(spacing: 6) {
                ForEach(0..<totalSteps, id: \.self) { idx in
                    Capsule()
                        .fill(idx <= currentStep ? SectionTheme.today.accentColor : Color.white.opacity(0.15))
                        .frame(height: 4)
                        .animation(.spring(response: 0.35), value: currentStep)
                }
            }
        }
        .padding(.horizontal, Spacing.lg)
        .padding(.top, Spacing.md)
        .padding(.bottom, Spacing.xs)
    }

    // MARK: - Step 1: Welcome & Name
    private var stepWelcomeAndName: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [SectionTheme.today.accentColor.opacity(0.35), Color.clear],
                                center: .center,
                                startRadius: 10,
                                endRadius: 80
                            )
                        )
                        .frame(width: 132, height: 132)

                    EmberView(
                        stage: .flame,
                        mood: emberMood(for: selectedPersonality),
                        size: 86
                    )
                }
                .padding(.top, 4)

                VStack(spacing: 6) {
                    Text("Meet Ember")
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Your adaptive training companion who evolves as you lift, hydrate, and recover.")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.65))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, Spacing.md)
                }

                // Name Input
                VStack(alignment: .leading, spacing: 8) {
                    Text("WHAT SHOULD EMBER CALL YOU?")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .foregroundStyle(SectionTheme.today.accentColor)
                        .tracking(1.2)

                    TextField("Enter your first name (optional)", text: $userName)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white)
                        .textInputAutocapitalization(.words)
                        .autocorrectionDisabled()
                        .submitLabel(.done)
                        .onSubmit { hideKeyboard() }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 13)
                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 14))
                        .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.white.opacity(0.14), lineWidth: 1))
                }
                .padding(.horizontal, Spacing.md)

                // Personality Tone Cards
                VStack(alignment: .leading, spacing: 10) {
                    Text("CHOOSE EMBER'S VOICE & TONE")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .foregroundStyle(SectionTheme.today.accentColor)
                        .tracking(1.2)

                    ForEach(PersonalityTone.allCases) { tone in
                        let isSelected = selectedPersonality == tone
                        Button {
                            hideKeyboard()
                            selectedPersonality = tone
                            emberPersonalityTone = tone.rawValue
                            HapticFeedbackManager.shared.lightImpact()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: toneIcon(for: tone))
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundStyle(isSelected ? SectionTheme.today.accentColor : Color.white.opacity(0.55))
                                    .frame(width: 28)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(tone.rawValue)
                                        .font(.system(size: 15, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                    Text(tone.subtitle)
                                        .font(.system(size: 11, design: .rounded))
                                        .foregroundStyle(Color.white.opacity(0.6))
                                }

                                Spacer()

                                if isSelected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(SectionTheme.today.accentColor)
                                }
                            }
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(isSelected ? SectionTheme.today.accentColor.opacity(0.14) : Color.white.opacity(0.04))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(isSelected ? SectionTheme.today.accentColor.opacity(0.45) : Color.white.opacity(0.08), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, Spacing.md)
                .padding(.bottom, Spacing.lg)
            }
        }
        .scrollIndicators(.hidden)
    }

    // MARK: - Step 2: Primary Fitness Goal
    private var stepPrimaryGoal: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                VStack(spacing: 6) {
                    Text("What's your main focus?")
                        .font(.system(size: 26, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                    Text("We'll calibrate your daily calories, protein, and hydration around this goal.")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.65))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, Spacing.md)
                }
                .padding(.top, Spacing.sm)

                VStack(spacing: 12) {
                    ForEach(FitnessGoal.allCases) { goal in
                        let isSelected = selectedGoal == goal
                        Button {
                            selectedGoal = goal
                            primaryGoalRaw = goal.rawValue
                            HapticFeedbackManager.shared.lightImpact()
                        } label: {
                            HStack(spacing: 14) {
                                ZStack {
                                    Circle()
                                        .fill(isSelected ? SectionTheme.today.accentColor.opacity(0.22) : Color.white.opacity(0.07))
                                        .frame(width: 44, height: 44)
                                    Image(systemName: goal.icon)
                                        .font(.system(size: 18, weight: .bold))
                                        .foregroundStyle(isSelected ? SectionTheme.today.accentColor : Color.white.opacity(0.65))
                                }

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(goal.rawValue)
                                        .font(.system(size: 16, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                    Text(goal.subtitle)
                                        .font(.system(size: 12, design: .rounded))
                                        .foregroundStyle(Color.white.opacity(0.6))
                                }

                                Spacer()

                                if isSelected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .font(.system(size: 20))
                                        .foregroundStyle(SectionTheme.today.accentColor)
                                }
                            }
                            .padding(14)
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(isSelected ? SectionTheme.today.accentColor.opacity(0.14) : Color.white.opacity(0.04))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 16)
                                    .stroke(isSelected ? SectionTheme.today.accentColor.opacity(0.45) : Color.white.opacity(0.08), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, Spacing.md)
                .padding(.bottom, Spacing.lg)
            }
        }
        .scrollIndicators(.hidden)
    }

    // MARK: - Step 3: Units & Body Metrics
    private var stepUnitsAndMetrics: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                VStack(spacing: 6) {
                    Text("About You")
                        .font(.system(size: 26, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Used only on-device to estimate your daily energy and hydration needs.")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.65))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, Spacing.md)
                }
                .padding(.top, Spacing.sm)

                // Segmented Unit System
                Picker("Unit System", selection: $selectedUnitSystem) {
                    ForEach(UnitSystem.allCases) { system in
                        Text(system.rawValue).tag(system)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, Spacing.md)
                .onChange(of: selectedUnitSystem) { _, newValue in
                    weightUnit = newValue == .metric ? "kg" : "lbs"
                    waterUnit = newValue == .metric ? "ml" : "oz"
                    HapticFeedbackManager.shared.lightImpact()
                }

                // Body Stats Card
                VStack(spacing: 16) {
                    // Biological Sex
                    HStack {
                        Text("Biological Sex")
                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                            .foregroundStyle(.white)
                        Spacer()
                        Picker("Sex", selection: $biologicalSex) {
                            Text("Male").tag("male")
                            Text("Female").tag("female")
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 160)
                    }

                    Divider().background(Color.white.opacity(0.08))

                    // Age Stepper
                    metricStepperRow(
                        title: "Age",
                        displayValue: "\(age) yrs",
                        onDecrement: { age = max(14, age - 1) },
                        onIncrement: { age = min(90, age + 1) }
                    )

                    Divider().background(Color.white.opacity(0.08))

                    // Height Control
                    if selectedUnitSystem == .metric {
                        VStack(spacing: 6) {
                            HStack {
                                Text("Height")
                                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white)
                                Spacer()
                                Text("\(Int(heightCm.rounded())) cm")
                                    .font(.system(size: 16, weight: .black, design: .rounded))
                                    .foregroundStyle(SectionTheme.today.accentColor)
                            }
                            Slider(value: $heightCm, in: 140...220, step: 1)
                                .tint(SectionTheme.today.accentColor)
                        }
                    } else {
                        let totalInches = Int((heightCm / 2.54).rounded())
                        let feet = totalInches / 12
                        let inches = totalInches % 12
                        HStack {
                            Text("Height")
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white)
                            Spacer()
                            Text("\(feet)' \(inches)\"")
                                .font(.system(size: 16, weight: .black, design: .rounded))
                                .foregroundStyle(SectionTheme.today.accentColor)
                            HStack(spacing: 6) {
                                stepperCircleButton(systemName: "minus") {
                                    heightCm = max(122, heightCm - 2.54)
                                }
                                stepperCircleButton(systemName: "plus") {
                                    heightCm = min(228, heightCm + 2.54)
                                }
                            }
                        }
                    }

                    Divider().background(Color.white.opacity(0.08))

                    // Weight Slider + Fine-Tune
                    VStack(spacing: 6) {
                        HStack {
                            Text("Current Weight")
                                .font(.system(size: 14, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white)
                            Spacer()
                            Text(selectedUnitSystem == .metric
                                 ? String(format: "%.1f kg", currentWeightKg)
                                 : String(format: "%.0f lbs", currentWeightKg * 2.20462))
                                .font(.system(size: 16, weight: .black, design: .rounded))
                                .foregroundStyle(SectionTheme.today.accentColor)
                        }
                        HStack(spacing: 10) {
                            stepperCircleButton(systemName: "minus") {
                                currentWeightKg = max(40, currentWeightKg - (selectedUnitSystem == .metric ? 0.5 : 0.4536))
                            }
                            Slider(value: $currentWeightKg, in: 40...180, step: 0.5)
                                .tint(SectionTheme.today.accentColor)
                            stepperCircleButton(systemName: "plus") {
                                currentWeightKg = min(180, currentWeightKg + (selectedUnitSystem == .metric ? 0.5 : 0.4536))
                            }
                        }
                    }
                }
                .padding(Spacing.md)
                .layeredGlass(accent: SectionTheme.today.accentColor, cornerRadius: 18)
                .padding(.horizontal, Spacing.md)

                // Activity Level
                VStack(alignment: .leading, spacing: 10) {
                    Text("DAILY ACTIVITY LEVEL")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .foregroundStyle(SectionTheme.today.accentColor)
                        .tracking(1.2)

                    ForEach(ActivityLevel.allCases) { level in
                        let isSelected = activityLevel == level
                        Button {
                            activityLevel = level
                            HapticFeedbackManager.shared.lightImpact()
                        } label: {
                            HStack(spacing: 12) {
                                ZStack {
                                    Circle()
                                        .fill(isSelected ? SectionTheme.today.accentColor.opacity(0.2) : Color.white.opacity(0.08))
                                        .frame(width: 38, height: 38)
                                    Image(systemName: level.icon)
                                        .font(.system(size: 15, weight: .bold))
                                        .foregroundStyle(isSelected ? SectionTheme.today.accentColor : Color.white.opacity(0.6))
                                }

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(level.rawValue)
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                    Text(level.description)
                                        .font(.system(size: 11, design: .rounded))
                                        .foregroundStyle(Color.white.opacity(0.55))
                                }

                                Spacer()

                                if isSelected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(SectionTheme.today.accentColor)
                                }
                            }
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(isSelected ? SectionTheme.today.accentColor.opacity(0.14) : Color.white.opacity(0.04))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(isSelected ? SectionTheme.today.accentColor.opacity(0.45) : Color.white.opacity(0.08), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, Spacing.md)
                .padding(.bottom, Spacing.lg)
            }
        }
        .scrollIndicators(.hidden)
    }

    // MARK: - Step 4: Training Routine & Schedule
    private var stepTrainingRoutine: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                VStack(spacing: 6) {
                    Text("Your Training Rhythm")
                        .font(.system(size: 26, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Tailors workout suggestions and recovery tracking from Day 1.")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.65))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, Spacing.md)
                }
                .padding(.top, Spacing.sm)

                // Days Per Week
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text("WORKOUTS PER WEEK")
                            .font(.system(size: 11, weight: .black, design: .rounded))
                            .foregroundStyle(SectionTheme.workouts.accentColor)
                            .tracking(1.2)
                        Spacer()
                        Text("\(daysPerWeek) days / wk")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                    }

                    HStack(spacing: 8) {
                        ForEach(2...7, id: \.self) { days in
                            let isSelected = daysPerWeek == days
                            Button {
                                daysPerWeek = days
                                targetDaysPerWeek = days
                                HapticFeedbackManager.shared.lightImpact()
                            } label: {
                                Text("\(days)")
                                    .font(.system(size: 15, weight: .black, design: .rounded))
                                    .foregroundStyle(isSelected ? .black : .white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(
                                        isSelected ? SectionTheme.workouts.accentColor : Color.white.opacity(0.07),
                                        in: RoundedRectangle(cornerRadius: 10)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(Spacing.md)
                .layeredGlass(accent: SectionTheme.workouts.accentColor, cornerRadius: 16)
                .padding(.horizontal, Spacing.md)

                // Preferred Split
                VStack(alignment: .leading, spacing: 10) {
                    Text("PREFERRED SPLIT")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .foregroundStyle(SectionTheme.today.accentColor)
                        .tracking(1.2)

                    ForEach(TrainingSplit.allCases) { split in
                        let isSelected = selectedSplit == split
                        Button {
                            selectedSplit = split
                            preferredSplitRaw = split.rawValue
                            HapticFeedbackManager.shared.lightImpact()
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: split.icon)
                                    .font(.system(size: 17, weight: .bold))
                                    .foregroundStyle(isSelected ? SectionTheme.today.accentColor : Color.white.opacity(0.55))
                                    .frame(width: 26)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(split.rawValue)
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                    Text(split.subtitle)
                                        .font(.system(size: 11, design: .rounded))
                                        .foregroundStyle(Color.white.opacity(0.55))
                                }

                                Spacer()

                                if isSelected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(SectionTheme.today.accentColor)
                                }
                            }
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 14)
                                    .fill(isSelected ? SectionTheme.today.accentColor.opacity(0.14) : Color.white.opacity(0.04))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(isSelected ? SectionTheme.today.accentColor.opacity(0.45) : Color.white.opacity(0.08), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, Spacing.md)

                // Equipment Access
                VStack(alignment: .leading, spacing: 10) {
                    Text("EQUIPMENT ACCESS")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .foregroundStyle(SectionTheme.today.accentColor)
                        .tracking(1.2)

                    HStack(spacing: 8) {
                        ForEach(EquipmentLevel.allCases) { level in
                            let isSelected = equipmentLevel == level
                            Button {
                                equipmentLevel = level
                                preferredEquipmentRaw = level.rawValue
                                HapticFeedbackManager.shared.lightImpact()
                            } label: {
                                VStack(spacing: 6) {
                                    Image(systemName: level.icon)
                                        .font(.system(size: 18, weight: .bold))
                                    Text(level.rawValue)
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .multilineTextAlignment(.center)
                                }
                                .foregroundStyle(isSelected ? .black : .white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 12)
                                .padding(.horizontal, 6)
                                .background(
                                    isSelected ? SectionTheme.today.accentColor : Color.white.opacity(0.06),
                                    in: RoundedRectangle(cornerRadius: 12)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(.horizontal, Spacing.md)
                .padding(.bottom, Spacing.lg)
            }
        }
        .scrollIndicators(.hidden)
    }

    // MARK: - Step 5: Personalized Plan
    private var stepPersonalizedPlan: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                VStack(spacing: 6) {
                    Text("Your Ember Blueprint")
                        .font(.system(size: 26, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                    Text("Tailored to \(selectedGoal.rawValue.lowercased()) at \(daysPerWeek) sessions/week. Fine-tune anytime.")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.65))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, Spacing.md)
                }
                .padding(.top, Spacing.sm)

                // Blueprint Summary Card
                VStack(spacing: 18) {
                    HStack(spacing: 12) {
                        blueprintMetric(
                            title: "DAILY CALORIES",
                            value: "\(dailyCalorieTarget)",
                            unit: "kcal",
                            color: SectionTheme.workouts.accentColor
                        )
                        blueprintMetric(
                            title: "DAILY WATER",
                            value: selectedUnitSystem == .metric
                                ? "\(dailyWaterTargetMl)"
                                : "\(Int((Double(dailyWaterTargetMl) / 29.5735).rounded()))",
                            unit: selectedUnitSystem == .metric ? "ml" : "oz",
                            color: SectionTheme.hydration.accentColor
                        )
                    }

                    Divider().background(Color.white.opacity(0.1))

                    HStack(spacing: 12) {
                        blueprintMetric(
                            title: "PROTEIN",
                            value: "\(Int(dailyProteinGrams))",
                            unit: "g",
                            color: Color.red
                        )
                        blueprintMetric(
                            title: "CARBS",
                            value: "\(Int(dailyCarbsGrams))",
                            unit: "g",
                            color: SectionTheme.nutrition.accentColor
                        )
                        blueprintMetric(
                            title: "FAT",
                            value: "\(Int(dailyFatGrams))",
                            unit: "g",
                            color: Color.orange
                        )
                    }
                }
                .padding(Spacing.md)
                .layeredGlass(accent: SectionTheme.today.accentColor, cornerRadius: 20)
                .padding(.horizontal, Spacing.md)

                // Fine-Tuning Sliders
                VStack(spacing: 16) {
                    VStack(spacing: 6) {
                        HStack {
                            Text("Calorie Target")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Spacer()
                            Text("\(dailyCalorieTarget) kcal")
                                .font(.system(size: 13, weight: .black, design: .rounded))
                                .foregroundStyle(SectionTheme.workouts.accentColor)
                        }
                        Slider(
                            value: Binding(
                                get: { Double(dailyCalorieTarget) },
                                set: { dailyCalorieTarget = Int($0.rounded()) }
                            ),
                            in: 1200...4500,
                            step: 50
                        )
                        .tint(SectionTheme.workouts.accentColor)
                    }

                    VStack(spacing: 6) {
                        HStack {
                            Text("Protein Target")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Spacer()
                            Text("\(Int(dailyProteinGrams)) g")
                                .font(.system(size: 13, weight: .black, design: .rounded))
                                .foregroundStyle(Color.red)
                        }
                        Slider(value: $dailyProteinGrams, in: 60...300, step: 5)
                            .tint(Color.red)
                    }

                    VStack(spacing: 6) {
                        HStack {
                            Text("Hydration Target")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Spacer()
                            Text("\(dailyWaterTargetMl) ml")
                                .font(.system(size: 13, weight: .black, design: .rounded))
                                .foregroundStyle(SectionTheme.hydration.accentColor)
                        }
                        Slider(
                            value: Binding(
                                get: { Double(dailyWaterTargetMl) },
                                set: { dailyWaterTargetMl = Int($0.rounded()) }
                            ),
                            in: 1500...5000,
                            step: 100
                        )
                        .tint(SectionTheme.hydration.accentColor)
                    }
                }
                .padding(Spacing.md)
                .layeredGlass(accent: SectionTheme.today.accentColor, cornerRadius: 16)
                .padding(.horizontal, Spacing.md)
                .padding(.bottom, Spacing.lg)
            }
        }
        .scrollIndicators(.hidden)
    }

    // MARK: - Step 6: Permissions
    private var stepPermissions: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                VStack(spacing: 6) {
                    Text("Stay Effortlessly in Sync")
                        .font(.system(size: 26, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                    Text("Only enable what helps you. Everything works offline too.")
                        .font(.system(size: 14, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.65))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, Spacing.md)
                }
                .padding(.top, Spacing.sm)

                VStack(spacing: 12) {
                    permissionRow(
                        icon: "bell.badge.fill",
                        color: SectionTheme.hydration.accentColor,
                        title: "Smart Hydration & Workout Nudges",
                        subtitle: "Gentle reminders tuned to your schedule—never spammy.",
                        isOn: $notificationAuthorized
                    )

                    permissionRow(
                        icon: "capsule.fill",
                        color: SectionTheme.workouts.accentColor,
                        title: "Dynamic Island Live Timers",
                        subtitle: "Shows rest countdowns and quick water taps on your Lock Screen.",
                        isOn: $liveActivitiesEnabled
                    )

                    permissionRow(
                        icon: "mic.fill",
                        color: SectionTheme.today.accentColor,
                        title: "On-Device Voice Logging",
                        subtitle: "Log sets, meals, and water hands-free. Audio never leaves your iPhone.",
                        isOn: $voiceLoggingEnabled
                    )
                }
                .padding(.horizontal, Spacing.md)

                HStack(spacing: 10) {
                    Image(systemName: "lock.shield.fill")
                        .font(.system(size: 18))
                        .foregroundStyle(.green)
                    Text("100% private on-device storage via SwiftData. No ads, no tracking.")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.7))
                }
                .padding(14)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.green.opacity(0.1), in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.green.opacity(0.25), lineWidth: 1))
                .padding(.horizontal, Spacing.md)
                .padding(.bottom, Spacing.lg)
            }
        }
        .scrollIndicators(.hidden)
    }

    // MARK: - Bottom CTA Button
    private var bottomButton: some View {
        VStack(spacing: 10) {
            Button {
                hideKeyboard()
                handleBottomButtonTap()
            } label: {
                HStack(spacing: 8) {
                    Text(currentStep == totalSteps - 1 ? "Enable & Start" : "Continue")
                        .font(.system(size: 16, weight: .bold, design: .rounded))
                    Image(systemName: currentStep == totalSteps - 1 ? "bolt.fill" : "arrow.right")
                        .font(.system(size: 14, weight: .bold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(
                    LinearGradient(
                        colors: [SectionTheme.today.accentColor, SectionTheme.workouts.accentColor],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(Capsule())
                .shadow(color: SectionTheme.today.accentColor.opacity(0.4), radius: 12, x: 0, y: 6)
            }

            if currentStep == totalSteps - 1 {
                Button("Start without permissions") {
                    completeOnboarding()
                }
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.6))
            }
        }
        .padding(.horizontal, Spacing.xl)
        .padding(.bottom, Spacing.lg)
        .padding(.top, Spacing.xs)
    }

    // MARK: - Helper Subviews
    private func metricStepperRow(
        title: String,
        displayValue: String,
        onDecrement: @escaping () -> Void,
        onIncrement: @escaping () -> Void
    ) -> some View {
        HStack {
            Text(title)
                .font(.system(size: 14, weight: .semibold, design: .rounded))
                .foregroundStyle(.white)
            Spacer()
            Text(displayValue)
                .font(.system(size: 16, weight: .black, design: .rounded))
                .foregroundStyle(SectionTheme.today.accentColor)
                .padding(.trailing, 6)
            HStack(spacing: 6) {
                stepperCircleButton(systemName: "minus", action: onDecrement)
                stepperCircleButton(systemName: "plus", action: onIncrement)
            }
        }
    }

    private func stepperCircleButton(systemName: String, action: @escaping () -> Void) -> some View {
        Button {
            action()
            HapticFeedbackManager.shared.lightImpact()
        } label: {
            Image(systemName: systemName)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: 30, height: 30)
                .background(Color.white.opacity(0.1), in: Circle())
        }
        .buttonStyle(.plain)
    }

    private func blueprintMetric(title: String, value: String, unit: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.system(size: 9, weight: .black, design: .rounded))
                .foregroundStyle(color)
                .tracking(0.8)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: 22, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                Text(unit)
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.6))
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func permissionRow(
        icon: String,
        color: Color,
        title: String,
        subtitle: String,
        isOn: Binding<Bool>
    ) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.18))
                    .frame(width: 40, height: 40)
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(color)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text(subtitle)
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.6))
            }

            Spacer()

            Toggle("", isOn: isOn)
                .labelsHidden()
                .tint(color)
        }
        .padding(14)
        .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08), lineWidth: 1))
    }

    private func toneIcon(for tone: PersonalityTone) -> String {
        switch tone {
        case .encouraging: return "heart.fill"
        case .fiery: return "flame.fill"
        case .stoic: return "mountain.2.fill"
        case .playful: return "sparkles"
        }
    }

    private func emberMood(for tone: PersonalityTone) -> EmberMood {
        switch tone {
        case .encouraging: return .energized
        case .fiery: return .hyped
        case .stoic: return .hydrated
        case .playful: return .hyped
        }
    }

    // MARK: - Step Actions & Target Calculation
    private func handleBottomButtonTap() {
        HapticFeedbackManager.shared.lightImpact()
        if currentStep < totalSteps - 1 {
            if currentStep == 3 {
                recalculateTargets()
            }
            withAnimation(.spring()) {
                currentStep += 1
            }
        } else {
            requestPermissionsAndFinish()
        }
    }

    private func recalculateTargets() {
        let sexOffset: Double = biologicalSex == "female" ? -161.0 : 5.0
        let bmr = (10.0 * currentWeightKg) + (6.25 * heightCm) - (5.0 * Double(age)) + sexOffset
        let activityMultiplier: Double
        switch activityLevel {
        case .sedentary: activityMultiplier = 1.2
        case .lightlyActive: activityMultiplier = 1.375
        case .moderatelyActive: activityMultiplier = 1.55
        case .veryActive: activityMultiplier = 1.725
        }
        let tdee = bmr * activityMultiplier

        let goalOffset: Double
        let proteinPerKg: Double
        let fatPerKg: Double
        switch selectedGoal {
        case .buildMuscle:
            goalOffset = 250
            proteinPerKg = 2.0
            fatPerKg = 0.85
        case .loseFat:
            goalOffset = -450
            proteinPerKg = 2.1
            fatPerKg = 0.75
        case .recompTone:
            goalOffset = 0
            proteinPerKg = 2.0
            fatPerKg = 0.8
        case .strengthPerformance:
            goalOffset = 200
            proteinPerKg = 2.1
            fatPerKg = 0.9
        case .generalHealth:
            goalOffset = 0
            proteinPerKg = 1.6
            fatPerKg = 0.8
        }

        let calories = max(1300, Int(((tdee + goalOffset) / 50.0).rounded() * 50.0))
        let protein = (currentWeightKg * proteinPerKg / 5.0).rounded() * 5.0
        let fat = (currentWeightKg * fatPerKg / 5.0).rounded() * 5.0
        let remainingCal = max(200.0, Double(calories) - (protein * 4.0) - (fat * 9.0))
        let carbs = (remainingCal / 4.0 / 5.0).rounded() * 5.0

        let trainingWaterBonus = Double(daysPerWeek) * 60.0
        let rawWater = (currentWeightKg * 35.0) + trainingWaterBonus
        let water = max(1750, min(5000, Int((rawWater / 250.0).rounded() * 250.0)))

        dailyCalorieTarget = calories
        dailyProteinGrams = protein
        dailyFatGrams = fat
        dailyCarbsGrams = carbs
        dailyWaterTargetMl = water
    }

    private func requestPermissionsAndFinish() {
        Task {
            if notificationAuthorized {
                let granted = await NotificationManager.shared.requestAuthorization()
                if granted {
                    NotificationManager.shared.isRemindersEnabled = true
                    NotificationManager.shared.updateHydrationReminderSchedule(intervalMinutes: 60)
                }
            }
            await MainActor.run {
                completeOnboarding()
            }
        }
    }

    private func completeOnboarding() {
        let trimmedName = userName.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalName = trimmedName.isEmpty ? "Athlete" : trimmedName

        let targetProfile: UserProfile
        if let existing = userProfiles.first {
            targetProfile = existing
        } else {
            let created = UserProfile()
            modelContext.insert(created)
            targetProfile = created
        }

        targetProfile.name = finalName
        targetProfile.age = age
        targetProfile.heightCm = heightCm
        targetProfile.weightKg = currentWeightKg
        targetProfile.biologicalSex = biologicalSex
        targetProfile.dailyCalorieTarget = dailyCalorieTarget
        targetProfile.dailyWaterTargetMl = dailyWaterTargetMl
        targetProfile.dailyProteinTargetGrams = dailyProteinGrams
        targetProfile.dailyCarbsTargetGrams = dailyCarbsGrams
        targetProfile.dailyFatTargetGrams = dailyFatGrams
        targetProfile.liveActivitiesEnabled = liveActivitiesEnabled

        _ = modelContext.safeSave(actionDescription: "saving onboarding profile")
        HydrationSyncService.shared.refreshFromContext(modelContext)

        emberPersonalityTone = selectedPersonality.rawValue
        targetDaysPerWeek = daysPerWeek
        weightUnit = selectedUnitSystem == .metric ? "kg" : "lbs"
        waterUnit = selectedUnitSystem == .metric ? "ml" : "oz"
        primaryGoalRaw = selectedGoal.rawValue
        preferredSplitRaw = selectedSplit.rawValue
        preferredEquipmentRaw = equipmentLevel.rawValue
        hasOnboarded = true

        dismiss()
    }
}

// MARK: - Settings Sheet
public struct SettingsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Query private var userProfiles: [UserProfile]

    @AppStorage("emberPersonalityTone") private var emberPersonalityTone: String = "Encouraging"
    @AppStorage("weightUnit") private var weightUnit: String = "kg"
    @AppStorage("waterUnit") private var waterUnit: String = "ml"
    @AppStorage("hasOnboarded") private var hasOnboarded: Bool = true
    @State private var showingOnboardingReplay: Bool = false

    private var profile: UserProfile {
        userProfiles.first ?? UserProfile()
    }

    public init() {}

    public var body: some View {
        NavigationStack {
            Form {
                Section("Units") {
                    Picker("Weight Unit", selection: $weightUnit) {
                        Text("Kilograms (kg)").tag("kg")
                        Text("Pounds (lbs)").tag("lbs")
                    }
                    Picker("Water Unit", selection: $waterUnit) {
                        Text("Milliliters (ml)").tag("ml")
                        Text("Fluid Ounces (oz)").tag("oz")
                    }
                }

                Section("Ember Companion") {
                    Picker("Personality Tone", selection: $emberPersonalityTone) {
                        ForEach(PersonalityTone.allCases) { tone in
                            Text(tone.rawValue).tag(tone.rawValue)
                        }
                    }
                }

                Section("Onboarding") {
                    Button("Replay Setup Flow") {
                        showingOnboardingReplay = true
                    }
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showingOnboardingReplay) {
                OnboardingSheet()
            }
        }
    }
}

// MARK: - ShareSheet
public struct ShareSheet: UIViewControllerRepresentable {
    public let activityItems: [Any]

    public init(activityItems: [Any]) {
        self.activityItems = activityItems
    }

    public func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    public func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

#Preview {
    OnboardingSheet()
}
