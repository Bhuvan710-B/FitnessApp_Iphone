import Foundation
import ActivityKit
import SwiftUI

public struct RunningActivityInfo: Identifiable, Hashable {
    public let id: String
    public let typeName: String
    public let summary: String
}

@MainActor
public final class ActivityCoordinator: ObservableObject {
    public static let shared = ActivityCoordinator()
    
    @Published public private(set) var areActivitiesEnabled: Bool = false
    @Published public private(set) var activeWorkoutActivityId: String? = nil
    @Published public private(set) var activeWaterReminderId: String? = nil
    @Published public private(set) var runningActivities: [RunningActivityInfo] = []
    
    @Published public private(set) var lastError: String? = nil
    @Published public private(set) var lastErrorTimestamp: Date? = nil
    
    private var workoutActivity: Activity<WorkoutActivityAttributes>?
    private var waterReminderActivity: Activity<WaterActivityAttributes>?
    private var workoutObserverTask: Task<Void, Never>?
    private var waterObserverTask: Task<Void, Never>?
    private var waterDismissTask: Task<Void, Never>?
    
    private let errorKey = "lastActivityError"
    private let errorTimeKey = "lastActivityErrorTimestamp"
    
    private init() {
        checkAuthorization()
        loadPersistedError()
        setupPushToStartTokenObserver()
        setupDarwinWorkoutObserver()
        if let act = Activity<WorkoutActivityAttributes>.activities.first {
            self.workoutActivity = act
            self.activeWorkoutActivityId = act.id
            observeWorkoutActivity(act)
        }
        for waterAct in Activity<WaterActivityAttributes>.activities {
            if HydrationSyncService.shared.isDateInEffectiveToday(waterAct.content.state.timestamp) {
                self.waterReminderActivity = waterAct
                self.activeWaterReminderId = waterAct.id
                observeWaterActivity(waterAct)
                break
            } else {
                Task {
                    await waterAct.end(nil, dismissalPolicy: .immediate)
                    await MainActor.run { self.refreshRunningActivities() }
                }
            }
        }
        refreshRunningActivities()
    }
    
    public func checkAuthorization() {
        areActivitiesEnabled = ActivityAuthorizationInfo().areActivitiesEnabled
    }
    
    private func loadPersistedError() {
        let defaults = UserDefaults.standard
        lastError = defaults.string(forKey: errorKey)
        if let timestamp = defaults.object(forKey: errorTimeKey) as? Date {
            lastErrorTimestamp = timestamp
        }
    }
    
    private func recordError(_ message: String) {
        lastError = message
        lastErrorTimestamp = Date()
        let defaults = UserDefaults.standard
        defaults.set(message, forKey: errorKey)
        defaults.set(lastErrorTimestamp, forKey: errorTimeKey)
        print("[ActivityCoordinator] Error: \(message)")
    }
    
    private func clearError() {
        lastError = nil
        lastErrorTimestamp = nil
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: errorKey)
        defaults.removeObject(forKey: errorTimeKey)
    }
    
    // MARK: - R1. Clean Leftover Activities on App Launch
    public func endAllLeftoverActivities() {
        print("[ActivityCoordinator] Enforcing R1: Ending all leftover unmanaged activities...")
        Task {
            // End all leftover water reminder activities
            for activity in Activity<WaterActivityAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            // End all leftover workout activities
            for activity in Activity<WorkoutActivityAttributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            
            await MainActor.run {
                self.workoutActivity = nil
                self.waterReminderActivity = nil
                self.activeWorkoutActivityId = nil
                self.activeWaterReminderId = nil
                self.refreshRunningActivities()
            }
        }
    }
    
    public func clearEndedWaterActivity() {
        waterDismissTask?.cancel()
        waterDismissTask = nil
        waterObserverTask?.cancel()
        waterObserverTask = nil
        if let active = waterReminderActivity,
           active.activityState == .ended || active.activityState == .dismissed || Activity<WaterActivityAttributes>.activities.isEmpty {
            waterReminderActivity = nil
            activeWaterReminderId = nil
        } else if Activity<WaterActivityAttributes>.activities.isEmpty {
            waterReminderActivity = nil
            activeWaterReminderId = nil
        }
        refreshRunningActivities()
    }
    
    private func observeWaterActivity(_ activity: Activity<WaterActivityAttributes>) {
        waterObserverTask?.cancel()
        waterObserverTask = Task {
            for await state in activity.activityStateUpdates {
                if state == .ended || state == .dismissed {
                    await MainActor.run {
                        if self.waterReminderActivity?.id == activity.id {
                            self.waterReminderActivity = nil
                            self.activeWaterReminderId = nil
                        }
                        self.refreshRunningActivities()
                    }
                    break
                }
            }
        }
    }
    
    /// Checks all running water activities and immediately kills any from yesterday or a previous day
    public func cleanStalePreviousDayActivities() {
        let activities = Activity<WaterActivityAttributes>.activities
        guard !activities.isEmpty else { return }
        
        for activity in activities {
            let timestamp = activity.content.state.timestamp
            if !HydrationSyncService.shared.isDateInEffectiveToday(timestamp) {
                print("[ActivityCoordinator] Ending stale previous-day water activity: \(activity.id) recorded at \(timestamp)")
                if self.waterReminderActivity?.id == activity.id {
                    self.waterReminderActivity = nil
                    self.activeWaterReminderId = nil
                }
                Task {
                    await activity.end(nil, dismissalPolicy: .immediate)
                    await MainActor.run {
                        self.refreshRunningActivities()
                    }
                }
            }
        }
    }
    
    public func updateWaterReminder(currentMl: Int, targetMl: Int) {
        guard let activity = waterReminderActivity ?? Activity<WaterActivityAttributes>.activities.first else {
            return
        }
        
        if !HydrationSyncService.shared.isDateInEffectiveToday(activity.content.state.timestamp) {
            self.waterReminderActivity = nil
            self.activeWaterReminderId = nil
            Task {
                await activity.end(nil, dismissalPolicy: .immediate)
                await MainActor.run { self.refreshRunningActivities() }
            }
            return
        }
        
        let previousMl = activity.content.state.currentAmountMl
        let previousTarget = activity.content.state.targetAmountMl
        let delta = currentMl - previousMl
        
        if delta == 0 && previousTarget == targetMl && currentMl < targetMl {
            return
        }
        
        var state = activity.content.state
        state.currentAmountMl = currentMl
        state.targetAmountMl = targetMl
        state.timestamp = HydrationSyncService.shared.effectiveDate
        
        waterDismissTask?.cancel()
        
        if delta > 0 {
            let token = UUID().uuidString
            UserDefaults.standard.set(token, forKey: "activeWaterLogToken")
            state.isSuccess = true
            state.amountLogged = delta
            let goalReached = currentMl >= targetMl
            state.successText = goalReached ? "Goal Reached! 🌟" : "+\(delta) ml logged"
            let finalState = state
            waterDismissTask = Task { @MainActor in
                await activity.update(.init(state: finalState, staleDate: nil))
                self.refreshRunningActivities()
                try? await Task.sleep(nanoseconds: 2_200_000_000)
                guard !Task.isCancelled,
                      UserDefaults.standard.string(forKey: "activeWaterLogToken") == token else { return }
                await activity.end(nil, dismissalPolicy: .immediate)
                if self.waterReminderActivity?.id == activity.id {
                    self.waterReminderActivity = nil
                    self.activeWaterReminderId = nil
                }
                self.refreshRunningActivities()
            }
        } else if currentMl >= targetMl {
            let token = UUID().uuidString
            UserDefaults.standard.set(token, forKey: "activeWaterLogToken")
            state.isSuccess = true
            state.successText = "🎉 Daily Goal Reached!"
            state.amountLogged = 0
            let finalState = state
            waterDismissTask = Task { @MainActor in
                await activity.update(.init(state: finalState, staleDate: nil))
                self.refreshRunningActivities()
                try? await Task.sleep(nanoseconds: 2_200_000_000)
                guard !Task.isCancelled,
                      UserDefaults.standard.string(forKey: "activeWaterLogToken") == token else { return }
                await activity.end(nil, dismissalPolicy: .immediate)
                if self.waterReminderActivity?.id == activity.id {
                    self.waterReminderActivity = nil
                    self.activeWaterReminderId = nil
                }
                self.refreshRunningActivities()
            }
        } else {
            UserDefaults.standard.removeObject(forKey: "activeWaterLogToken")
            state.isSuccess = false
            state.amountLogged = 0
            let finalState = state
            Task { @MainActor in
                await activity.update(.init(state: finalState, staleDate: nil))
                self.refreshRunningActivities()
            }
        }
    }
    
    public func refreshRunningActivities() {
        checkAuthorization()
        var list: [RunningActivityInfo] = []
        
        for act in Activity<WorkoutActivityAttributes>.activities {
            let state = act.content.state
            let info = RunningActivityInfo(
                id: act.id,
                typeName: "Ember Workout",
                summary: "\(state.exerciseName) • Set \(state.currentSet)/\(state.totalSets) • \(state.pose)"
            )
            list.append(info)
        }
        
        for act in Activity<WaterActivityAttributes>.activities {
            let state = act.content.state
            let info = RunningActivityInfo(
                id: act.id,
                typeName: "Water Reminder",
                summary: "\(state.currentAmountMl)/\(state.targetAmountMl)ml • \(state.message)"
            )
            list.append(info)
        }
        
        self.runningActivities = list
    }
    
    // MARK: - R2. Water Reminder Island
    public func fireWaterReminder(
        currentMl: Int? = nil,
        targetMl: Int? = nil,
        message: String = "Time to hydrate! Keep your cellular power high.",
        force: Bool = false
    ) {
        checkAuthorization()
        guard areActivitiesEnabled else {
            recordError("Live Activities disabled in iOS Settings")
            return
        }
        
        // 1. R5 Check: If workout is currently active, show temporary banner inside workout Island!
        if let currentWorkout = workoutActivity ?? Activity<WorkoutActivityAttributes>.activities.first {
            showReminderDuringWorkout(message: message, in: currentWorkout)
            return
        }
        
        // 2. Cancel any pending dismiss timer and resolve true current numbers for today fresh at this exact moment
        waterDismissTask?.cancel()
        waterDismissTask = nil
        
        let freshTotals = HydrationSyncService.shared.resolveFreshTodayTotals()
        let freshCurrent = currentMl ?? freshTotals.currentMl
        let freshTarget = targetMl ?? freshTotals.targetMl
        let effectiveNow = HydrationSyncService.shared.effectiveDate
        
        // 3. Hydration Learning Check (Part 3): Skip automatic reminder if user already logged recently on effective today or goal reached
        if !force {
            let defaults = UserDefaults.standard
            let lastLogTs = defaults.double(forKey: "lastWaterLogTimestamp")
            let lastLogDate = lastLogTs > 0 ? Date(timeIntervalSince1970: lastLogTs) : nil
            let skipCheck = HydrationLearningService.shared.shouldSkipReminder(
                currentMl: freshCurrent,
                targetMl: freshTarget,
                lastLogDate: lastLogDate
            )
            if skipCheck.shouldSkip {
                print("[ActivityCoordinator] Hydration reminder skipped: \(skipCheck.reason)")
                return
            }
        }
        
        // 4. Identify any stale previous-day activities to end sequentially before starting fresh
        let allWater = Activity<WaterActivityAttributes>.activities
        let staleActivities = allWater.filter { !HydrationSyncService.shared.isDateInEffectiveToday($0.content.state.timestamp) }
        
        if !staleActivities.isEmpty {
            self.waterReminderActivity = nil
            self.activeWaterReminderId = nil
            Task { @MainActor in
                for stale in staleActivities {
                    await stale.end(nil, dismissalPolicy: .immediate)
                }
                self.startOrUpdateTodayWaterActivity(currentMl: freshCurrent, targetMl: freshTarget, message: message, effectiveNow: effectiveNow)
            }
        } else {
            startOrUpdateTodayWaterActivity(currentMl: freshCurrent, targetMl: freshTarget, message: message, effectiveNow: effectiveNow)
        }
    }
    
    private func startOrUpdateTodayWaterActivity(currentMl: Int, targetMl: Int, message: String, effectiveNow: Date) {
        let todayExisting = (waterReminderActivity ?? Activity<WaterActivityAttributes>.activities.first).flatMap {
            HydrationSyncService.shared.isDateInEffectiveToday($0.content.state.timestamp) ? $0 : nil
        }
        
        if let existing = todayExisting {
            self.waterReminderActivity = existing
            self.activeWaterReminderId = existing.id
            observeWaterActivity(existing)
            
            var state = existing.content.state
            state.currentAmountMl = currentMl
            state.targetAmountMl = targetMl
            state.message = message
            state.timestamp = effectiveNow
            state.isSuccess = false
            state.isSnoozed = false
            state.amountLogged = 0
            let updatedState = state
            Task { @MainActor in
                await existing.update(.init(state: updatedState, staleDate: Date().addingTimeInterval(30 * 60)))
                self.refreshRunningActivities()
            }
            return
        }
        
        let attributes = WaterActivityAttributes(title: "Hydration Alert")
        let state = WaterActivityAttributes.ContentState(
            currentAmountMl: currentMl,
            targetAmountMl: targetMl,
            message: message,
            reminderTypeRaw: "water",
            isSuccess: false,
            successText: "+250 ml logged",
            isSnoozed: false,
            amountLogged: 0,
            timestamp: effectiveNow
        )
        
        let staleDate = Date().addingTimeInterval(30 * 60)
        do {
            let activity = try Activity<WaterActivityAttributes>.request(
                attributes: attributes,
                content: .init(state: state, staleDate: staleDate)
            )
            self.waterReminderActivity = activity
            self.activeWaterReminderId = activity.id
            self.observeWaterActivity(activity)
            self.clearError()
            self.refreshRunningActivities()
            print("[ActivityCoordinator] Water Reminder Island started: \(activity.id) with \(currentMl)/\(targetMl)ml")
        } catch {
            recordError("Failed to start water reminder: \(error.localizedDescription)")
        }
    }
    
    // R5: Reminder during active workout
    private func showReminderDuringWorkout(message: String, in activity: Activity<WorkoutActivityAttributes>) {
        var state = activity.content.state
        state.temporaryReminderMessage = message
        
        Task {
            await activity.update(.init(state: state, staleDate: nil))
            // Revert after 5 seconds back to standard workout state
            try? await Task.sleep(nanoseconds: 5_000_000_000)
            var reverted = activity.content.state
            reverted.temporaryReminderMessage = nil
            await activity.update(.init(state: reverted, staleDate: nil))
        }
    }
    
    public func cancelAllActivities() {
        endWaterReminder()
        endWorkout()
    }
    
    public func endWaterReminder() {
        guard let activity = waterReminderActivity ?? Activity<WaterActivityAttributes>.activities.first else {
            activeWaterReminderId = nil
            refreshRunningActivities()
            return
        }
        Task {
            await activity.end(nil, dismissalPolicy: .immediate)
            await MainActor.run {
                self.waterReminderActivity = nil
                self.activeWaterReminderId = nil
                self.refreshRunningActivities()
            }
        }
    }
    
    // MARK: - R3. Ember Workout Island
    public func startWorkout(
        exerciseName: String = "Bench Press",
        currentSet: Int = 1,
        totalSets: Int = 4,
        weightKg: Double = 80.0,
        reps: Int = 10
    ) {
        checkAuthorization()
        guard areActivitiesEnabled else {
            recordError("Live Activities disabled in iOS Settings")
            return
        }
        
        // End any leftover workout activities first
        for act in Activity<WorkoutActivityAttributes>.activities {
            Task { await act.end(nil, dismissalPolicy: .immediate) }
        }
        
        let attributes = WorkoutActivityAttributes(sessionName: "Live Workout")
        let state = WorkoutActivityAttributes.ContentState(
            exerciseName: exerciseName,
            currentSet: currentSet,
            totalSets: totalSets,
            weightKg: weightKg,
            reps: reps,
            poseRaw: "idle",
            isResting: false,
            restEndDate: nil,
            restSecondsTotal: 60,
            workoutStartDate: Date(),
            isEndingSummary: false,
            summaryXpEarned: 0,
            evolutionProgress: 0.0,
            temporaryReminderMessage: nil
        )
        
        do {
            let activity = try Activity<WorkoutActivityAttributes>.request(
                attributes: attributes,
                content: .init(state: state, staleDate: nil)
            )
            self.workoutActivity = activity
            self.activeWorkoutActivityId = activity.id
            self.observeWorkoutActivity(activity)
            self.clearError()
            self.refreshRunningActivities()
            print("[ActivityCoordinator] Workout Island started: \(activity.id)")
        } catch {
            recordError("Failed to start workout activity: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Workout Quick Log In-Progress Island
    public func startWorkoutLogging(sessionTitle: String) {
        checkAuthorization()
        guard areActivitiesEnabled else { return }
        if workoutActivity != nil { return }
        
        let attributes = WorkoutActivityAttributes(sessionName: sessionTitle)
        let state = WorkoutActivityAttributes.ContentState(
            exerciseName: sessionTitle.isEmpty ? "Quick Workout Log" : sessionTitle,
            currentSet: 1,
            totalSets: 1,
            weightKg: 0.0,
            reps: 0,
            poseRaw: "idle",
            isResting: false,
            workoutStartDate: Date(),
            isQuickLog: true
        )
        
        do {
            let activity = try Activity<WorkoutActivityAttributes>.request(
                attributes: attributes,
                content: .init(state: state, staleDate: nil)
            )
            self.workoutActivity = activity
            self.activeWorkoutActivityId = activity.id
            self.observeWorkoutActivity(activity)
            self.clearError()
            self.refreshRunningActivities()
        } catch {
            recordError("Failed to start quick log activity: \(error.localizedDescription)")
        }
    }
    
    public func endWorkoutLogging() {
        guard let activity = (workoutActivity ?? Activity<WorkoutActivityAttributes>.activities.first(where: { $0.content.state.isQuickLog })),
              activity.content.state.isQuickLog else { return }
        Task {
            await activity.end(nil, dismissalPolicy: .immediate)
            await MainActor.run {
                if self.workoutActivity?.id == activity.id {
                    self.workoutActivity = nil
                    self.activeWorkoutActivityId = nil
                }
                self.refreshRunningActivities()
            }
        }
    }

    public func cancelWorkoutImmediately() {
        let activities = Activity<WorkoutActivityAttributes>.activities
        guard !activities.isEmpty || workoutActivity != nil else {
            activeWorkoutActivityId = nil
            refreshRunningActivities()
            return
        }
        Task {
            for activity in activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
            if let current = self.workoutActivity {
                await current.end(nil, dismissalPolicy: .immediate)
            }
            await MainActor.run {
                self.workoutActivity = nil
                self.activeWorkoutActivityId = nil
                self.refreshRunningActivities()
            }
        }
    }
    
    public func observeWorkoutActivity(_ activity: Activity<WorkoutActivityAttributes>) {
        workoutObserverTask?.cancel()
        workoutObserverTask = Task {
            for await content in activity.contentUpdates {
                await MainActor.run {
                    self.refreshRunningActivities()
                    NotificationCenter.default.post(
                        name: NSNotification.Name("LiveWorkoutIslandStateChanged"),
                        object: nil,
                        userInfo: ["state": content.state]
                    )
                }
            }
        }
    }
    
    private func setupDarwinWorkoutObserver() {
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        CFNotificationCenterAddObserver(
            center,
            Unmanaged.passUnretained(self).toOpaque(),
            { _, observer, _, _, _ in
                guard let observer = observer else { return }
                let coordinator = Unmanaged<ActivityCoordinator>.fromOpaque(observer).takeUnretainedValue()
                Task { @MainActor in
                    coordinator.handleDarwinWorkoutAction()
                }
            },
            "com.bhuvan.fitness.workout.action" as CFString,
            nil,
            .deliverImmediately
        )
    }
    
    private func handleDarwinWorkoutAction() {
        refreshRunningActivities()
        let defaults = UserDefaults.standard
        let action = defaults.string(forKey: "pendingWorkoutAction") ?? ""
        if let act = workoutActivity ?? Activity<WorkoutActivityAttributes>.activities.first {
            NotificationCenter.default.post(
                name: NSNotification.Name("LiveWorkoutIslandActionNotification"),
                object: nil,
                userInfo: ["action": action, "state": act.content.state]
            )
        }
    }
    
    public func updateWorkoutPose(pose: String) {
        guard let activity = workoutActivity ?? Activity<WorkoutActivityAttributes>.activities.first else { return }
        var state = activity.content.state
        state.poseRaw = pose
        Task {
            await activity.update(.init(state: state, staleDate: nil))
            await MainActor.run { self.refreshRunningActivities() }
        }
    }
    
    public func updateWorkoutProgress(
        exerciseName: String,
        currentSet: Int,
        totalSets: Int,
        weightKg: Double,
        reps: Int,
        pose: String = "idle",
        isResting: Bool = false,
        restEndDate: Date? = nil,
        restSecondsRemaining: Int = 0,
        restTotalSeconds: Int = 60
    ) {
        guard let activity = workoutActivity ?? Activity<WorkoutActivityAttributes>.activities.first else { return }
        let effectiveRestEndDate: Date?
        if let restEndDate = restEndDate {
            effectiveRestEndDate = restEndDate
        } else if isResting && restSecondsRemaining > 0 {
            effectiveRestEndDate = Date().addingTimeInterval(TimeInterval(restSecondsRemaining))
        } else {
            effectiveRestEndDate = nil
        }
        
        let state = WorkoutActivityAttributes.ContentState(
            exerciseName: exerciseName,
            currentSet: currentSet,
            totalSets: totalSets,
            weightKg: weightKg,
            reps: reps,
            poseRaw: pose,
            isResting: isResting,
            restEndDate: effectiveRestEndDate,
            restSecondsTotal: restTotalSeconds,
            workoutStartDate: activity.content.state.workoutStartDate,
            isEndingSummary: false,
            summaryXpEarned: 0,
            evolutionProgress: 0.0,
            temporaryReminderMessage: nil
        )
        Task {
            await activity.update(.init(state: state, staleDate: nil))
            await MainActor.run { self.refreshRunningActivities() }
        }
    }
    
    // MARK: - R4. State 6: New Personal Record (auto-ends in 12 s)
    public func triggerNewPR(
        exerciseName: String = "Bench Press",
        weightKg: Double = 80.0,
        reps: Int = 6,
        deltaKg: Double = 5.0
    ) {
        guard let activity = workoutActivity ?? Activity<WorkoutActivityAttributes>.activities.first else {
            startWorkout(exerciseName: exerciseName, currentSet: 3, totalSets: 5, weightKg: weightKg, reps: reps)
            Task {
                try? await Task.sleep(nanoseconds: 400_000_000)
                await MainActor.run {
                    self.triggerNewPR(exerciseName: exerciseName, weightKg: weightKg, reps: reps, deltaKg: deltaKg)
                }
            }
            return
        }
        
        var state = activity.content.state
        state.isPR = true
        state.prDeltaKg = deltaKg
        state.weightKg = weightKg
        state.reps = reps
        state.exerciseName = exerciseName
        state.poseRaw = "celebrate"
        
        Task {
            await activity.update(.init(state: state, staleDate: nil))
            await MainActor.run { self.refreshRunningActivities() }
            try? await Task.sleep(nanoseconds: 12_000_000_000)
            if let current = self.workoutActivity ?? Activity<WorkoutActivityAttributes>.activities.first, current.content.state.isPR {
                var normal = current.content.state
                normal.isPR = false
                normal.poseRaw = "lifting"
                await current.update(.init(state: normal, staleDate: nil))
                await MainActor.run { self.refreshRunningActivities() }
            }
        }
    }
    
    public func endWorkout(
        xpEarned: Int = 86,
        evolutionProgress: Double = 0.65,
        totalDurationSeconds: Int = 0,
        totalVolumeKg: Double = 0.0,
        totalSets: Int = 0
    ) {
        guard let activity = workoutActivity ?? Activity<WorkoutActivityAttributes>.activities.first else {
            activeWorkoutActivityId = nil
            refreshRunningActivities()
            return
        }
        
        // R3: 3-second summary state (XP, evolution progress), then end immediately
        var summaryState = activity.content.state
        summaryState.isEndingSummary = true
        summaryState.summaryXpEarned = xpEarned
        summaryState.evolutionProgress = evolutionProgress
        summaryState.poseRaw = "celebrate"
        if totalDurationSeconds > 0 { summaryState.totalDurationSeconds = totalDurationSeconds }
        if totalVolumeKg > 0 { summaryState.totalVolumeKg = totalVolumeKg }
        if totalSets > 0 { summaryState.totalSets = totalSets }
        
        Task {
            await activity.update(.init(state: summaryState, staleDate: nil))
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            await activity.end(nil, dismissalPolicy: .immediate)
            await MainActor.run {
                self.workoutActivity = nil
                self.activeWorkoutActivityId = nil
                self.refreshRunningActivities()
            }
        }
    }
    
    // MARK: - R6. Push-to-Start Hook (iOS 17.2+)
    private func setupPushToStartTokenObserver() {
        if #available(iOS 17.2, *) {
            Task {
                for await pushToken in Activity<WorkoutActivityAttributes>.pushToStartTokenUpdates {
                    let tokenString = pushToken.map { String(format: "%02x", $0) }.joined()
                    print("[ActivityCoordinator] Hook ready: pushToStartToken = \(tokenString)")
                    // Client hook ready for APNs push-to-start when remote server is linked
                }
            }
        }
    }
    
    // MARK: - Debug Helper: End All
    public func endAll() {
        endAllLeftoverActivities()
    }
    
    // MARK: - Debug Helper: Simultaneous Activities for Minimal Verification
    public func startSimultaneousActivitiesForMinimal() {
        startWorkout(exerciseName: "Barbell Bench Press", currentSet: 3, totalSets: 5, weightKg: 80, reps: 6)
        let totals = HydrationSyncService.shared.resolveFreshTodayTotals()
        let attributes = WaterActivityAttributes(title: "Hydration Alert")
        let state = WaterActivityAttributes.ContentState(
            currentAmountMl: totals.currentMl,
            targetAmountMl: totals.targetMl,
            message: "Time to hydrate!",
            reminderTypeRaw: "water",
            isSuccess: false,
            successText: "+250 ml logged",
            isSnoozed: false,
            amountLogged: 0,
            timestamp: HydrationSyncService.shared.effectiveDate
        )
        do {
            let act = try Activity<WaterActivityAttributes>.request(
                attributes: attributes,
                content: .init(state: state, staleDate: Date().addingTimeInterval(30 * 60))
            )
            self.waterReminderActivity = act
            self.activeWaterReminderId = act.id
            self.observeWaterActivity(act)
            self.refreshRunningActivities()
        } catch {
            print("[ActivityCoordinator] Failed simultaneous water activity: \(error)")
        }
    }
}

