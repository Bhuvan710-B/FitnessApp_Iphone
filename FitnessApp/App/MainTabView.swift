import SwiftUI
import SwiftData
import ActivityKit

public struct MainTabView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Query private var userProfiles: [UserProfile]
    @Query private var waterLogs: [WaterLog]
    @Query private var workoutSessions: [WorkoutSession]
    @AppStorage("hasOnboarded") private var hasOnboarded: Bool = false
    @AppStorage("hasRequestedNotificationAuth") private var hasRequestedNotificationAuth: Bool = false
    @AppStorage("developerDebugAction") private var developerDebugAction: String = ""
    
    @AppStorage("selectedTab") private var selectedTab: Int = 0
    @State private var showingOnboarding: Bool = false
    @State private var showingSettings: Bool = false
    @State private var showingDeveloperSheet: Bool = false
    @State private var showingIslandShowcase: Bool = false
    @State private var showingQuickLogFromURL: Bool = false
    @State private var showingAddMealTestSheet: Bool = false
    @State private var showingAddSupplyTestSheet: Bool = false
    @State private var showingShoppingListDirect: Bool = false
    @State private var showingAccountTestSheet: Bool = false
    @State private var showingMuscleDetailTestSheet: Bool = false
    @State private var showingVoiceSheet: Bool = false
    @State private var showingWhatTheAppStoresTest: Bool = false
    @State private var showingGhostManagerTest: Bool = false
    @State private var showingEmberCompanionTest: Bool = false
    @State private var hasCleanedLeftovers: Bool = false
    
    public init() {}
    
    private var currentSection: SectionTheme {
        switch selectedTab {
        case 0: return .today
        case 1: return .workouts
        case 2: return .hydration
        case 3: return .nutrition
        default: return .today
        }
    }
    
    public var body: some View {
        ZStack(alignment: .bottom) {
            // Ambient Animated Mesh Background that shifts per tab
            BackgroundGradientMesh(activeSection: currentSection)
            
            // Tab View Content (4 streamlined tabs)
            TabView(selection: $selectedTab) {
                DashboardView()
                    .tag(0)
                    .toolbar(.hidden, for: .tabBar)
                
                WorkoutListView()
                    .tag(1)
                    .toolbar(.hidden, for: .tabBar)
                
                HydrationTrackerView()
                    .tag(2)
                    .toolbar(.hidden, for: .tabBar)
                
                FuelAndStashView()
                    .tag(3)
                    .toolbar(.hidden, for: .tabBar)
            }
            
            // Top Floating Feedback / Undo Banner
            FloatingFeedbackBannerView()
            
            // Floating Thumb-Reachable Voice Mic & Bottom Tab Bar
            VStack(spacing: 8) {
                HStack {
                    Spacer()
                    Button {
                        showingVoiceSheet = true
                        HapticFeedbackManager.shared.lightImpact()
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "mic.fill")
                                .font(.system(size: 15, weight: .black))
                            Text("Log")
                                .font(.system(size: 13, weight: .black, design: .rounded))
                        }
                        .foregroundStyle(.black)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(
                            LinearGradient(
                                colors: [SectionTheme.workouts.accentColor, Color(red: 1.0, green: 0.65, blue: 0.2)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            in: Capsule()
                        )
                        .shadow(color: SectionTheme.workouts.accentColor.opacity(0.45), radius: 10, x: 0, y: 5)
                    }
                    .accessibilityLabel("Quick Voice Log")
                    .padding(.trailing, 20)
                }
                
                // Custom Floating Capsule Tab Bar with Matched Geometry Highlight
                FloatingTabBar(selectedTab: $selectedTab)
            }
        }
        .dismissKeyboardOnTap()
        .sheet(isPresented: $showingVoiceSheet) {
            VoiceLoggingSheet()
        }
        .sheet(isPresented: $showingOnboarding) {
            OnboardingSheet()
        }
        .sheet(isPresented: $showingSettings) {
            SettingsSheet()
        }
        .sheet(isPresented: $showingDeveloperSheet) {
            NavigationStack {
                DeveloperDebugView()
            }
        }
        .sheet(isPresented: $showingIslandShowcase) {
            EmberIslandShowcaseView()
        }
        .sheet(isPresented: $showingQuickLogFromURL) {
            QuickLogWorkoutSheet()
        }
        .sheet(isPresented: $showingAddMealTestSheet) {
            AddMealSheet()
        }
        .sheet(isPresented: $showingAddSupplyTestSheet) {
            AddSupplySheet()
        }
        .sheet(isPresented: $showingShoppingListDirect) {
            PantryShoppingListView()
        }
        .sheet(isPresented: $showingAccountTestSheet) {
            AccountProfileSheet()
        }
        .sheet(isPresented: $showingMuscleDetailTestSheet) {
            MuscleDetailView(status: MuscleRecommendationEngine.evaluate(muscle: .chest, sessions: workoutSessions))
        }
        .sheet(isPresented: $showingWhatTheAppStoresTest) {
            WhatTheAppStoresView()
        }
        .sheet(isPresented: $showingGhostManagerTest) {
            GhostExerciseManagerSheet()
        }
        .sheet(isPresented: $showingEmberCompanionTest) {
            EmberCompanionSheet(stage: .flame, mood: .hyped, streakDays: 14)
        }
        .onOpenURL { url in
            let action = url.host ?? url.path.replacingOccurrences(of: "/", with: "")
            switch action {
            case "quickLog":
                selectedTab = 1
                showingQuickLogFromURL = true
            case "workouts":
                selectedTab = 1
            case "startLiveWorkout":
                selectedTab = 1
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    NotificationCenter.default.post(name: NSNotification.Name("OpenStartLiveWorkoutSheet"), object: nil)
                }
            case "developer":
                showingDeveloperSheet = true
            case "fireWater":
                HydrationSyncService.shared.importPendingWaterIfNeeded(in: modelContext)
                HydrationSyncService.shared.refreshFromContext(modelContext)
                ActivityCoordinator.shared.fireWaterReminder(
                    message: "Give Ember a sip to keep glowing!",
                    force: true
                )
            case "tap250":
                Task {
                    try? await LogWaterIntent(amountMl: 250).perform()
                }
            case "startWorkout":
                ActivityCoordinator.shared.startWorkout(
                    exerciseName: "Barbell Bench Press",
                    currentSet: 3,
                    totalSets: 5,
                    weightKg: 80.0,
                    reps: 6
                )
            case "triggerPR":
                ActivityCoordinator.shared.triggerNewPR(
                    exerciseName: "Bench Press",
                    weightKg: 80.0,
                    reps: 6,
                    deltaKg: 5.0
                )
            case "endWorkout":
                ActivityCoordinator.shared.endWorkout(
                    xpEarned: 86,
                    evolutionProgress: 0.65,
                    totalDurationSeconds: 48 * 60,
                    totalVolumeKg: 9420.0,
                    totalSets: 14
                )
            case "endAll":
                ActivityCoordinator.shared.endAll()
            default:
                break
            }
        }
        .onChange(of: scenePhase) { _, newPhase in
            if newPhase == .active {
                HydrationSyncService.shared.importPendingWaterIfNeeded(in: modelContext)
                HydrationSyncService.shared.refreshFromContext(modelContext)
                ActivityCoordinator.shared.cleanStalePreviousDayActivities()
                ActivityCoordinator.shared.refreshRunningActivities()
            }
        }
        .onChange(of: developerDebugAction) { _, act in
            guard !act.isEmpty else { return }
            developerDebugAction = ""
            switch act {
            case "fireWater":
                HydrationSyncService.shared.importPendingWaterIfNeeded(in: modelContext)
                HydrationSyncService.shared.refreshFromContext(modelContext)
                ActivityCoordinator.shared.fireWaterReminder(
                    message: "Give Ember a sip to keep glowing!",
                    force: true
                )
            case "tap250":
                Task {
                    try? await LogWaterIntent(amountMl: 250).perform()
                }
            case "startWorkout":
                ActivityCoordinator.shared.startWorkout(
                    exerciseName: "Barbell Bench Press",
                    currentSet: 3,
                    totalSets: 5,
                    weightKg: 80.0,
                    reps: 6
                )
            case "completeSet":
                Task {
                    try? await CompleteSetIntent().perform()
                }
            case "skipRest":
                Task {
                    try? await SkipRestIntent().perform()
                }
            case "endWorkout":
                ActivityCoordinator.shared.endWorkout(
                    xpEarned: 86,
                    evolutionProgress: 0.65,
                    totalDurationSeconds: 48 * 60,
                    totalVolumeKg: 9420.0,
                    totalSets: 14
                )
            case "triggerPR":
                ActivityCoordinator.shared.triggerNewPR(
                    exerciseName: "Bench Press",
                    weightKg: 80.0,
                    reps: 6,
                    deltaKg: 5.0
                )
            case "endAll":
                ActivityCoordinator.shared.endAll()
            default:
                break
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            // Midnight transition or timezone change: refresh daily date-dependent states gracefully
            HydrationSyncService.shared.handleDayRollover(context: modelContext)
            ActivityCoordinator.shared.cleanStalePreviousDayActivities()
            NotificationCenter.default.post(name: NSNotification.Name("TitanDailyTransitionOccurred"), object: nil)
        }
        .onAppear {
            let args = ProcessInfo.processInfo.arguments
            initializeDefaultsIfNeeded()
            HydrationSyncService.shared.registerModelContext(modelContext)
            if args.contains("-resetDayOffset") {
                HydrationSyncService.shared.setSimulatedDayOffset(0, context: modelContext)
            }
            HydrationSyncService.shared.importPendingWaterIfNeeded(in: modelContext)
            HydrationSyncService.shared.refreshFromContext(modelContext)
            ActivityCoordinator.shared.cleanStalePreviousDayActivities()
            NotificationManager.shared.onWaterLoggedFromNotification = { amount in
                HydrationSyncService.shared.logWater(amount: amount, in: modelContext)
            }
            if !hasCleanedLeftovers {
                hasCleanedLeftovers = true
                if args.contains("-endAll") {
                    ActivityCoordinator.shared.endAllLeftoverActivities()
                }
            }
            let isTestingDirectSheet = args.contains("-openWhatTheAppStores") ||
                                       args.contains("-openGhostExerciseManager") ||
                                       args.contains("-openEmberCompanion") ||
                                       args.contains("-openMuscleDetail") ||
                                       args.contains("-testWorkoutsTab") ||
                                       args.contains("-openPantry")
            if (!hasOnboarded || args.contains("-testOnboarding")) && !isTestingDirectSheet {
                showingOnboarding = true
            }
            if !hasRequestedNotificationAuth {
                hasRequestedNotificationAuth = true
                #if !targetEnvironment(simulator)
                Task {
                    let granted = await NotificationManager.shared.requestAuthorization()
                    if granted {
                        NotificationManager.shared.isRemindersEnabled = true
                        NotificationManager.shared.updateHydrationReminderSchedule(intervalMinutes: NotificationManager.shared.reminderIntervalMinutes)
                    }
                }
                #else
                NotificationManager.shared.isRemindersEnabled = true
                NotificationManager.shared.updateHydrationReminderSchedule(intervalMinutes: NotificationManager.shared.reminderIntervalMinutes)
                #endif
            } else if NotificationManager.shared.isRemindersEnabled {
                NotificationManager.shared.updateHydrationReminderSchedule(intervalMinutes: NotificationManager.shared.reminderIntervalMinutes)
            }
            
            if args.contains("-runGhostTests") {
                GhostEngineTests.runAllTests()
            }
            if args.contains("-tabToday") {
                DispatchQueue.main.async { selectedTab = 0 }
            }
            if args.contains("-tabHydration") {
                DispatchQueue.main.async { selectedTab = 2 }
            }
            if args.contains("-tabWorkouts") {
                DispatchQueue.main.async { selectedTab = 1 }
            }
            if args.contains("-tabNutrition") || args.contains("-tabFuelAndStash") {
                DispatchQueue.main.async { selectedTab = 3 }
            }
            if args.contains("-islandShowcase") {
                showingIslandShowcase = true
            }
            if args.contains("-openDeveloper") {
                showingDeveloperSheet = true
            }
            if args.contains("-openSettings") {
                showingSettings = true
            }
            if args.contains("-openStartLive") {
                selectedTab = 1
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    NotificationCenter.default.post(name: NSNotification.Name("OpenStartLiveWorkoutSheet"), object: nil)
                }
            }
            if args.contains("-openActiveWorkoutBench") {
                selectedTab = 1
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    NotificationCenter.default.post(
                        name: NSNotification.Name("OpenDirectActiveWorkout"),
                        object: nil,
                        userInfo: [
                            "exerciseName": "Barbell Bench Press",
                            "muscle": MuscleGroup.chest.rawValue,
                            "weight": 80.0,
                            "reps": 6,
                            "sets": 3
                        ]
                    )
                }
            }
            if args.contains("-openActiveWorkoutSquat") {
                selectedTab = 1
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    NotificationCenter.default.post(
                        name: NSNotification.Name("OpenDirectActiveWorkout"),
                        object: nil,
                        userInfo: [
                            "exerciseName": "Barbell Squat",
                            "muscle": MuscleGroup.legs.rawValue,
                            "weight": 100.0,
                            "reps": 5,
                            "sets": 3
                        ]
                    )
                }
            }
            if args.contains("-openAddMeal") {
                if args.contains("-testPantryDeductMeal") {
                    let descriptor = FetchDescriptor<SupplyItem>()
                    let allItems = (try? modelContext.fetch(descriptor)) ?? []
                    if !allItems.contains(where: { $0.name.localizedCaseInsensitiveContains("Chicken") }) {
                        let chicken = SupplyItem(name: "Chicken Breast", category: .meatAndEggs, storageLocation: .fridge, currentQuantity: 1.0, totalCapacity: 1.0, unit: "kg", restockThreshold: 0.2)
                        modelContext.insert(chicken)
                    }
                    if !allItems.contains(where: { $0.name.localizedCaseInsensitiveContains("Rice") }) {
                        let rice = SupplyItem(name: "Cooked White Rice", category: .grainsAndFlour, storageLocation: .cupboard, currentQuantity: 1000, totalCapacity: 1000, unit: "g", restockThreshold: 200)
                        modelContext.insert(rice)
                    }
                    try? modelContext.save()
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    showingAddMealTestSheet = true
                }
            }
            if args.contains("-openPantry") || args.contains("-testShoppingList") || args.contains("-testAddPantry") {
                selectedTab = 3
            }
            if args.contains("-openQuickLog") {
                selectedTab = 1
                showingQuickLogFromURL = true
            }
            if args.contains("-openAddSupply") {
                showingAddSupplyTestSheet = true
            }
            if args.contains("-openShoppingList") {
                if args.contains("-testShoppingWithItems") {
                    let descriptor = FetchDescriptor<SupplyItem>()
                    let items = (try? modelContext.fetch(descriptor)) ?? []
                    if items.isEmpty {
                        let eggs = SupplyItem(name: "Whole Eggs", category: .meatAndEggs, storageLocation: .fridge, currentQuantity: 2, totalCapacity: 12, unit: "eggs", restockThreshold: 6)
                        let yogurt = SupplyItem(name: "Greek Yogurt", category: .dairy, storageLocation: .fridge, currentQuantity: 500, totalCapacity: 500, unit: "g", restockThreshold: 100, expiryDate: Calendar.current.date(byAdding: .day, value: 1, to: Date()))
                        let oats = SupplyItem(name: "Rolled Oats", category: .grainsAndFlour, storageLocation: .cupboard, currentQuantity: 1000, totalCapacity: 1000, unit: "g", restockThreshold: 200)
                        oats.isTickedInShoppingList = true
                        modelContext.insert(eggs)
                        modelContext.insert(yogurt)
                        modelContext.insert(oats)
                        try? modelContext.save()
                    } else {
                        for item in items {
                            if item.name.localizedCaseInsensitiveContains("Egg") || item.name.localizedCaseInsensitiveContains("Chicken") {
                                item.currentQuantity = 1
                                item.restockThreshold = 6
                            }
                            if item.name.localizedCaseInsensitiveContains("Whey") || item.name.localizedCaseInsensitiveContains("Yogurt") {
                                item.expiryDate = Calendar.current.date(byAdding: .day, value: 1, to: Date())
                            }
                        }
                        try? modelContext.save()
                    }
                }
                showingShoppingListDirect = true
            }
            if args.contains("-openAccount") {
                showingAccountTestSheet = true
            }
            if args.contains("-openMuscleDetail") {
                // Ensure at least one workout session with chest sets exists for illustration
                let descriptor = FetchDescriptor<WorkoutSession>()
                let existing = (try? modelContext.fetch(descriptor)) ?? []
                if existing.isEmpty {
                    let sess = WorkoutSession(name: "Chest Hypertrophy", date: Date().addingTimeInterval(-3600 * 18), isCompleted: true)
                    let ex = ExerciseLog(exerciseName: "Barbell Bench Press", primaryMuscle: .chest)
                    ex.sets.append(SetRecord(setNumber: 1, weightKg: 80, reps: 8, isCompleted: true))
                    ex.sets.append(SetRecord(setNumber: 2, weightKg: 85, reps: 6, isCompleted: true))
                    ex.sets.append(SetRecord(setNumber: 3, weightKg: 85, reps: 6, isCompleted: true))
                    sess.exercises.append(ex)
                    modelContext.insert(sess)
                    try? modelContext.save()
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    showingMuscleDetailTestSheet = true
                }
            }
            if args.contains("-openWhatTheAppStores") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    showingWhatTheAppStoresTest = true
                }
            }
            if args.contains("-openGhostExerciseManager") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    showingGhostManagerTest = true
                }
            }
            if args.contains("-openEmberCompanion") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    showingEmberCompanionTest = true
                }
            }
            if args.contains("-testWorkoutsTab") {
                selectedTab = 1
                let descriptor = FetchDescriptor<WorkoutSession>()
                let existing = (try? modelContext.fetch(descriptor)) ?? []
                if existing.isEmpty {
                    let sess = WorkoutSession(name: "Upper Body Power", date: Date().addingTimeInterval(-86400 * 2), isCompleted: true)
                    sess.durationSeconds = 3120
                    let ex1 = ExerciseLog(exerciseName: "Barbell Bench Press", primaryMuscle: .chest)
                    ex1.sets.append(SetRecord(setNumber: 1, weightKg: 80, reps: 8, isCompleted: true))
                    ex1.sets.append(SetRecord(setNumber: 2, weightKg: 80, reps: 8, isCompleted: true))
                    ex1.sets.append(SetRecord(setNumber: 3, weightKg: 85, reps: 6, isCompleted: true))
                    sess.exercises.append(ex1)
                    modelContext.insert(sess)
                    try? modelContext.save()
                }
                if GhostEngine.shared.loadRaceHistory().isEmpty {
                    GhostEngine.shared.recordRace(exerciseName: "Bench Press", didBeatGhost: true, volumeDeltaKg: 120, beatenSetsCount: 3, totalSetsCount: 3)
                    GhostEngine.shared.recordRace(exerciseName: "Incline DB", didBeatGhost: true, volumeDeltaKg: 40, beatenSetsCount: 2, totalSetsCount: 3)
                    GhostEngine.shared.recordRace(exerciseName: "Barbell Squat", didBeatGhost: false, volumeDeltaKg: -60, beatenSetsCount: 1, totalSetsCount: 3)
                }
            }
            if args.contains("-openVoice") {
                showingVoiceSheet = true
            }
            if args.contains("-fireWater") {
                HydrationSyncService.shared.refreshFromContext(modelContext)
                ActivityCoordinator.shared.fireWaterReminder(
                    message: "Give Ember a sip to keep glowing!",
                    force: true
                )
            }
            if args.contains("-tap250Delayed") {
                var bgId: UIBackgroundTaskIdentifier = .invalid
                bgId = UIApplication.shared.beginBackgroundTask(withName: "TestTap250") {
                    if bgId != .invalid {
                        UIApplication.shared.endBackgroundTask(bgId)
                        bgId = .invalid
                    }
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
                    Task { @MainActor in
                        try? await LogWaterIntent(amountMl: 250).perform()
                        if bgId != .invalid {
                            UIApplication.shared.endBackgroundTask(bgId)
                            bgId = .invalid
                        }
                    }
                }
            }
            if args.contains("-logInApp250Delayed") {
                var bgId: UIBackgroundTaskIdentifier = .invalid
                bgId = UIApplication.shared.beginBackgroundTask(withName: "TestInApp250") {
                    if bgId != .invalid {
                        UIApplication.shared.endBackgroundTask(bgId)
                        bgId = .invalid
                    }
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 4.0) {
                    HydrationSyncService.shared.logWater(amount: 250, in: modelContext)
                    if bgId != .invalid {
                        UIApplication.shared.endBackgroundTask(bgId)
                        bgId = .invalid
                    }
                }
            }
            if args.contains("-startWorkout") {
                ActivityCoordinator.shared.startWorkout(
                    exerciseName: "Barbell Bench Press",
                    currentSet: 3,
                    totalSets: 5,
                    weightKg: 80.0,
                    reps: 6
                )
            }
            if args.contains("-triggerPR") {
                ActivityCoordinator.shared.triggerNewPR(
                    exerciseName: "Bench Press",
                    weightKg: 80.0,
                    reps: 6,
                    deltaKg: 5.0
                )
            }
            if args.contains("-endWorkout") {
                ActivityCoordinator.shared.endWorkout(
                    xpEarned: 86,
                    evolutionProgress: 0.65,
                    totalDurationSeconds: 48 * 60,
                    totalVolumeKg: 9420.0,
                    totalSets: 14
                )
            }
            if args.contains("-endAll") {
                ActivityCoordinator.shared.endAll()
            }
            if args.contains("-startSimultaneous") {
                ActivityCoordinator.shared.startSimultaneousActivitiesForMinimal()
            }
            if args.contains("-startRest") {
                if Activity<WorkoutActivityAttributes>.activities.isEmpty {
                    ActivityCoordinator.shared.startWorkout(
                        exerciseName: "Barbell Bench Press",
                        currentSet: 3,
                        totalSets: 5,
                        weightKg: 80.0,
                        reps: 6
                    )
                }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    ActivityCoordinator.shared.updateWorkoutProgress(
                        exerciseName: "Barbell Bench Press",
                        currentSet: 3,
                        totalSets: 5,
                        weightKg: 80.0,
                        reps: 6,
                        pose: "resting",
                        isResting: true,
                        restEndDate: Date().addingTimeInterval(45),
                        restTotalSeconds: 60
                    )
                }
            }
        }
    }
    
    private func initializeDefaultsIfNeeded() {
        if userProfiles.isEmpty {
            let defaultProfile = UserProfile(
                name: "Athlete",
                dailyCalorieTarget: 2400,
                dailyWaterTargetMl: 3000,
                dailyProteinTargetGrams: 160,
                dailyCarbsTargetGrams: 250,
                dailyFatTargetGrams: 70,
                isLavaAnimationTheme: true
            )
            modelContext.insert(defaultProfile)
            try? modelContext.save()
        }
        
        // Seed default completed past session so users immediately have Ghost Lift baseline to race
        let hasBenchHistory = workoutSessions.contains { session in
            session.isCompleted && session.exercises.contains { ex in
                ex.exerciseName == "Barbell Bench Press" && ex.sets.contains { $0.isCompleted && !$0.isWarmup }
            }
        }
        if !hasBenchHistory {
            let pastDate = Calendar.current.date(byAdding: .day, value: -2, to: Date()) ?? Date()
            let pastSession = WorkoutSession(
                name: "Chest & Triceps Day",
                date: pastDate,
                isCompleted: true,
                notes: "Historical bench workout"
            )
            pastSession.durationSeconds = 2700
            pastSession.completedAt = pastDate
            let benchLog = ExerciseLog(
                exerciseName: "Barbell Bench Press",
                primaryMuscle: .chest,
                orderIndex: 0
            )
            let s1 = SetRecord(setNumber: 1, weightKg: 80.0, reps: 5, isCompleted: true)
            s1.restSeconds = 90
            let s2 = SetRecord(setNumber: 2, weightKg: 80.0, reps: 5, isCompleted: true)
            s2.restSeconds = 90
            let s3 = SetRecord(setNumber: 3, weightKg: 80.0, reps: 5, isCompleted: true)
            s3.restSeconds = 90
            
            modelContext.insert(s1)
            modelContext.insert(s2)
            modelContext.insert(s3)
            benchLog.sets = [s1, s2, s3]
            modelContext.insert(benchLog)
            pastSession.exercises = [benchLog]
            modelContext.insert(pastSession)
            try? modelContext.save()
        }
    }
}
