import SwiftUI
import SwiftData
import ActivityKit

public struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query private var userProfiles: [UserProfile]
    @Query(sort: \WorkoutSession.date, order: .reverse) private var workoutSessions: [WorkoutSession]
    @Query(sort: \FoodLog.timestamp, order: .reverse) private var foodLogs: [FoodLog]
    @Query(sort: \WaterLog.timestamp, order: .reverse) private var waterLogs: [WaterLog]
    
    @ObservedObject private var coordinator = ActivityCoordinator.shared
    @ObservedObject private var hydrationSync = HydrationSyncService.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    
    @AppStorage("todaySteps") private var todaySteps: Int = 4250
    @AppStorage("stepGoal") private var stepGoal: Int = 10000
    @AppStorage("companionName") private var companionName: String = "Ember"
    @AppStorage("openEmberLab") private var openEmberLab: Bool = false
    @AppStorage("openDeveloperDebug") private var openDeveloperDebug: Bool = false
    
    @AppStorage("testOpenEmberCompanion") private var testOpenEmberCompanion: Bool = false
    @State private var showingAddMealSheet: Bool = false
    @State private var showingLogWorkoutSheet: Bool = false
    @State private var showingAccountSheet: Bool = false
    @State private var showingEmberCompanion: Bool = false
    @State private var showingEmberLab: Bool = false
    @State private var showingDeveloperDebug: Bool = false
    @State private var cardsSlideIn: Bool = false
    
    private var userProfile: UserProfile {
        userProfiles.first ?? UserProfile()
    }
    
    private var todayWaterTotal: Int {
        waterLogs.filter { HydrationSyncService.shared.isDateInEffectiveToday($0.timestamp) }.reduce(0) { $0 + $1.amountMl }
    }
    
    private var todayCaloriesTotal: Int {
        let calendar = Calendar.current
        return foodLogs.filter { calendar.isDateInToday($0.timestamp) }.reduce(0) { $0 + $1.calories }
    }
    
    private var todaySetsTotal: Int {
        let calendar = Calendar.current
        return workoutSessions.filter { calendar.isDateInToday($0.date) }.reduce(0) { $0 + $1.totalSetsCompleted }
    }
    
    private var currentStreakInfo: (streak: Int, isGraceActive: Bool) {
        let calendar = Calendar.autoupdatingCurrent
        let today = calendar.startOfDay(for: Date())
        let sessionDates = Set(workoutSessions.filter { $0.isCompleted }.map { calendar.startOfDay(for: $0.date) })
        
        guard !sessionDates.isEmpty else { return (0, false) }
        
        var streak = 0
        var graceUsed = false
        var checkDate = today
        
        // If haven't logged today yet, start checking from yesterday without breaking streak
        if !sessionDates.contains(checkDate) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: checkDate) else { return (0, false) }
            checkDate = yesterday
        }
        
        var currentDay = checkDate
        var consecutiveMisses = 0
        
        for _ in 0..<365 {
            if sessionDates.contains(currentDay) {
                streak += 1
                consecutiveMisses = 0
            } else {
                consecutiveMisses += 1
                if consecutiveMisses == 1 && !graceUsed {
                    // Forgive 1 missed rest day! (Ember Shield)
                    graceUsed = true
                    streak += 1
                } else {
                    break // 2 consecutive missed days breaks the streak
                }
            }
            guard let prev = calendar.date(byAdding: .day, value: -1, to: currentDay) else { break }
            currentDay = prev
        }
        return (max(1, streak), graceUsed)
    }
    
    private var currentStreak: Int {
        currentStreakInfo.streak
    }
    
    private var currentEmberStage: EmberStage {
        let days = max(1, currentStreak)
        switch days {
        case 1...3: return .spark
        case 4...10: return .ember
        case 11...25: return .flame
        case 26...45: return .blaze
        case 46...70: return .inferno
        default: return .starfire
        }
    }
    
    private var currentEmberMood: EmberMood {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: Date())
        
        if hour >= 21 || hour < 6 {
            return .sleepy
        }
        if todaySetsTotal > 0 {
            return todaySetsTotal >= 12 ? .hyped : .energized
        }
        let target = max(1, userProfile.dailyWaterTargetMl)
        let ratio = Double(todayWaterTotal) / Double(target)
        if ratio >= 0.8 {
            return .hydrated
        }
        if hour >= 12 && ratio < 0.35 {
            return .thirsty
        }
        return .energized
    }
    
    private var topRecommendedMuscle: MuscleRecoveryStatus? {
        MuscleRecommendationEngine.topRecommendedMuscles(sessions: workoutSessions).first
    }
    
    public init() {}
    
    public var body: some View {
        ScrollView {
            VStack(spacing: Spacing.lg) {
                // Header with Date & Stable Streak Flame
                headerView
                
                // HERO ENERGY ORB (Replaces concentric rings)
                EnergyOrbView(
                    calorieCurrent: todayCaloriesTotal,
                    calorieTarget: userProfile.dailyCalorieTarget,
                    setsCurrent: todaySetsTotal,
                    setsTarget: 16,
                    waterCurrentMl: todayWaterTotal,
                    waterTargetMl: userProfile.dailyWaterTargetMl
                )
                .animation(.spring(response: 0.5, dampingFraction: 0.8), value: todayWaterTotal)
                
                // Step Counter Card
                stepCountCard
                    .offset(y: cardsSlideIn ? 0 : 20)
                    .opacity(cardsSlideIn ? 1 : 0)
                
                // Quick Action Shortcuts Bar
                quickActionsBar
                    .offset(y: cardsSlideIn ? 0 : 30)
                    .opacity(cardsSlideIn ? 1 : 0)
                
                // Today's Activity Feed (Workouts, Nutrition, Fluid Summary)
                TodayTimelineFeed {
                    showingLogWorkoutSheet = true
                }
                .offset(y: cardsSlideIn ? 0 : 40)
                .opacity(cardsSlideIn ? 1 : 0)
            }
            .padding(.horizontal, Spacing.md)
            .padding(.top, Spacing.xs)
            .padding(.bottom, 96) // Space for floating tab bar
        }
        .scrollIndicators(.hidden)
        .sheet(isPresented: $showingAddMealSheet) {
            AddMealSheet()
        }
        .sheet(isPresented: $showingLogWorkoutSheet) {
            QuickLogWorkoutSheet()
        }
        .sheet(isPresented: $showingAccountSheet) {
            AccountProfileSheet()
        }
        .sheet(isPresented: $showingEmberCompanion) {
            EmberCompanionSheet(
                stage: currentEmberStage,
                mood: currentEmberMood,
                streakDays: max(1, currentStreak)
            )
        }
        .sheet(isPresented: $showingEmberLab) {
            EmberLabView()
        }
        .sheet(isPresented: $showingDeveloperDebug) {
            NavigationStack {
                DeveloperDebugView()
            }
        }
        .onAppear {
            if testOpenEmberCompanion || ProcessInfo.processInfo.arguments.contains("-openEmberCompanion") {
                showingEmberCompanion = true
            }
            if openDeveloperDebug {
                openDeveloperDebug = false
                showingDeveloperDebug = true
            }
            if openEmberLab {
                showingEmberLab = true
            }
            HydrationSyncService.shared.registerModelContext(modelContext)
            HydrationSyncService.shared.importPendingWaterIfNeeded(in: modelContext)
            HydrationSyncService.shared.refreshFromContext(modelContext, syncToIsland: false)
            withAnimation(reduceMotion ? .none : .spring(response: 0.7, dampingFraction: 0.75).delay(0.1)) {
                cardsSlideIn = true
            }
        }
        .onChange(of: openDeveloperDebug) { _, val in
            if val {
                openDeveloperDebug = false
                showingDeveloperDebug = true
            }
        }
    }
    
    // MARK: - Subviews
    private var headerView: some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                Text(hydrationSync.effectiveDate.formatted(date: .abbreviated, time: .omitted).uppercased())
                    .font(.system(size: 11, weight: .black, design: .rounded))
                    .tracking(1.8)
                    .foregroundStyle(SectionTheme.today.accentColor)
                Text("Today's Pulse")
                    .font(.sectionHeader())
                    .foregroundStyle(.white)
            }
            
            Spacer()
            
            HStack(spacing: 8) {
                // Living Ember Companion in the Top Corner
                Button {
                    showingEmberCompanion = true
                    HapticFeedbackManager.shared.lightImpact()
                } label: {
                    HStack(spacing: 6) {
                        EmberView(
                            stage: currentEmberStage,
                            mood: currentEmberMood,
                            event: .idle,
                            size: 26
                        )
                        .frame(width: 26, height: 26)
                        
                        VStack(alignment: .leading, spacing: 0) {
                            Text(companionName)
                                .font(.system(size: 11, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                            Text("\(max(1, currentStreak))D • \(currentEmberMood.rawValue)")
                                .font(.system(size: 8, weight: .bold, design: .rounded))
                                .foregroundStyle(currentEmberMood.coreColor)
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.06), in: Capsule())
                    .overlay(Capsule().stroke(currentEmberMood.midColor.opacity(0.4), lineWidth: 1))
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                
                // Account & Profile Button (Top Right)
                Button {
                    showingAccountSheet = true
                } label: {
                    ZStack {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [SectionTheme.today.accentColor, SectionTheme.workouts.accentColor],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                )
                            )
                            .frame(width: 32, height: 32)
                        
                        Text(userProfile.name.prefix(1).uppercased())
                            .font(.system(size: 13, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                    }
                    .overlay(Circle().stroke(Color.white.opacity(0.25), lineWidth: 1))
                    .shadow(color: SectionTheme.today.accentColor.opacity(0.3), radius: 6, x: 0, y: 2)
                    .contentShape(Circle())
                }
                .buttonStyle(.plain)
            }
        }
    }
    
    // MARK: - Step Count Card
    private var stepCountCard: some View {
        let stepProgress = min(1.0, Double(todaySteps) / Double(max(1, stepGoal)))
        let km = String(format: "%.1f", Double(todaySteps) * 0.00075)
        let kcalBurned = Int(Double(todaySteps) * 0.04)
        
        return HStack(spacing: 16) {
            ZStack {
                Circle()
                    .stroke(Color.white.opacity(0.08), lineWidth: 4.5)
                    .frame(width: 52, height: 52)
                
                Circle()
                    .trim(from: 0, to: CGFloat(stepProgress))
                    .stroke(
                        LinearGradient(
                            colors: [Color.green, Color.cyan],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 4.5, lineCap: .round)
                    )
                    .frame(width: 52, height: 52)
                    .rotationEffect(.degrees(-90))
                    .shadow(color: Color.green.opacity(0.5), radius: 6, x: 0, y: 0)
                
                Image(systemName: "figure.walk")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundStyle(.green)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("\(todaySteps)")
                        .font(.system(size: 22, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .contentTransition(.numericText())
                    
                    Text("/ \(stepGoal) steps")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.5))
                }
                
                HStack(spacing: 8) {
                    Text("\(km) km walked")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.65))
                    Text("•")
                        .foregroundStyle(Color.white.opacity(0.3))
                    Text("~\(kcalBurned) kcal active")
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.green.opacity(0.95))
                }
            }
            
            Spacer()
            
            // Clean Auto-Tracking Status Pill
            HStack(spacing: 4) {
                Circle()
                    .fill(Color.green)
                    .frame(width: 6, height: 6)
                Text("Syncing")
                    .font(.system(size: 10, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.green)
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(Color.green.opacity(0.12), in: Capsule())
            .overlay(Capsule().stroke(Color.green.opacity(0.25), lineWidth: 1))
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(white: 0.08).opacity(0.85))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    Color.green.opacity(0.35),
                                    Color.white.opacity(0.06),
                                    Color.clear
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
                .shadow(color: Color.green.opacity(0.08), radius: 12, y: 6)
        )
    }
    
    // MARK: - Quick Action Shortcuts
    private var quickActionsBar: some View {
        HStack(spacing: Spacing.sm) {
            actionPill(title: "+ Workout", icon: "dumbbell.fill", color: SectionTheme.workouts.accentColor) {
                showingLogWorkoutSheet = true
            }
            actionPill(title: "+ 250ml", icon: "drop.fill", color: SectionTheme.hydration.accentColor) {
                logQuickWater()
            }
            actionPill(title: "+ Food", icon: "leaf.fill", color: SectionTheme.nutrition.accentColor) {
                showingAddMealSheet = true
            }
        }
    }
    
    private func actionPill(title: String, icon: String, color: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 7) {
                ZStack {
                    Circle()
                        .fill(color.opacity(0.18))
                        .frame(width: 22, height: 22)
                    Image(systemName: icon)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(color)
                }
                Text(title)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 11)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color(white: 0.08).opacity(0.85))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        color.opacity(0.35),
                                        Color.white.opacity(0.06),
                                        Color.clear
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1
                            )
                    )
                    .shadow(color: color.opacity(0.12), radius: 8, y: 4)
            )
        }
        .buttonStyle(.plain)
    }
    
    private func muscleOfTheDayCard(_ rec: MuscleRecoveryStatus) -> some View {
        let readinessPct = Int(rec.recoveryPercentage * 100)
        let muscleColor = rec.muscle.tintColor
        
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                HStack(spacing: 5) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 11, weight: .bold))
                    Text("MUSCLE OF THE DAY")
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .tracking(1.2)
                }
                .foregroundStyle(muscleColor)
                
                Spacer()
                
                // Recovery Readiness Badge
                HStack(spacing: 4) {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 6, height: 6)
                        .shadow(color: Color.green.opacity(0.8), radius: 3)
                    Text("\(readinessPct)% READY")
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .foregroundStyle(.green)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.green.opacity(0.12), in: Capsule())
            }
            
            HStack(spacing: 14) {
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(muscleColor.opacity(0.15))
                        .frame(width: 48, height: 48)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(muscleColor.opacity(0.3), lineWidth: 1)
                        )
                    
                    Image(systemName: rec.muscle.systemImage)
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(muscleColor)
                }
                
                VStack(alignment: .leading, spacing: 3) {
                    Text(rec.muscle.rawValue)
                        .font(.system(size: 17, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    
                    Text("Top lift: \(rec.recommendedExercises.first?.name ?? "Compound Movement")")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.65))
                }
                
                Spacer()
                
                Button {
                    showingLogWorkoutSheet = true
                } label: {
                    Text("Log Lift")
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(muscleColor, in: Capsule())
                        .shadow(color: muscleColor.opacity(0.4), radius: 8, y: 3)
                }
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(white: 0.08).opacity(0.85))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    muscleColor.opacity(0.35),
                                    Color.white.opacity(0.06),
                                    Color.clear
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
                .shadow(color: muscleColor.opacity(0.1), radius: 12, y: 6)
        )
    }
    
    private func logQuickWater() {
        HydrationSyncService.shared.logWater(amount: 250, in: modelContext)
        HapticFeedbackManager.shared.success()
    }
}
