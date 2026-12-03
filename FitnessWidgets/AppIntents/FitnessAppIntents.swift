import AppIntents
import ActivityKit
import Foundation
import WidgetKit

// MARK: - R2: Water Log Intent from Island / Notifications / Widgets
public struct LogWaterIntent: LiveActivityIntent {
    public static var title: LocalizedStringResource = "Log Water Intake"
    public static var description: IntentDescription = IntentDescription("Logs water intake directly from Dynamic Island")
    
    @Parameter(title: "Amount (ml)", default: 250)
    public var amountMl: Int
    
    public init() {
        self.amountMl = 250
    }
    
    public init(amountMl: Int) {
        self.amountMl = amountMl
    }
    
    public func perform() async throws -> some IntentResult {
        let logged = max(25, min(5000, amountMl > 0 ? amountMl : 250))
        let actionToken = UUID().uuidString
        
        let defaults = UserDefaults.standard
        let effectiveOffset = defaults.integer(forKey: "simulatedDayOffsetDays")
        let effectiveDate = effectiveOffset != 0
            ? (Calendar.autoupdatingCurrent.date(byAdding: .day, value: effectiveOffset, to: Date()) ?? Date())
            : Date()
        
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let todayKey = formatter.string(from: effectiveDate)
        
        let isMainAppProcess = (Bundle.main.bundleIdentifier == "com.bhuvan.fitness.app")
        
        // 1. Record delta so the app imports it into SwiftData immediately (no double-counting!)
        let currentPending = defaults.integer(forKey: "pendingWaterMl")
        defaults.set(currentPending + logged, forKey: "pendingWaterMl")
        defaults.set(actionToken, forKey: "activeWaterLogToken")
        defaults.set(effectiveDate.timeIntervalSince1970, forKey: "lastWaterLogTimestamp")
        
        let previousSavedToday = (defaults.string(forKey: "lastHydrationDateString") == todayKey)
            ? defaults.integer(forKey: "todayWaterLoggedMl")
            : 0
        defaults.set(previousSavedToday + logged, forKey: "todayWaterLoggedMl")
        defaults.set(todayKey, forKey: "lastHydrationDateString")
        
        if let groupDefaults = UserDefaults(suiteName: "group.com.titan.fitness") {
            let groupPrevToday = (groupDefaults.string(forKey: "lastHydrationDateString") == todayKey)
                ? groupDefaults.integer(forKey: "todayWaterLoggedMl")
                : 0
            groupDefaults.set(groupPrevToday + logged, forKey: "todayWaterLoggedMl")
            groupDefaults.set(todayKey, forKey: "lastHydrationDateString")
            if !isMainAppProcess {
                let groupPending = groupDefaults.integer(forKey: "pendingWaterMl")
                groupDefaults.set(groupPending + logged, forKey: "pendingWaterMl")
            }
        }
        
        // 2. Notify the app immediately BEFORE the 2.2s celebration delay so in-app UI adds at once
        if isMainAppProcess {
            NotificationCenter.default.post(name: NSNotification.Name("TitanPendingWaterUpdated"), object: nil)
        }
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        CFNotificationCenterPostNotification(center, CFNotificationName("com.bhuvan.fitness.water.logged" as CFString), nil, nil, true)
        if !isMainAppProcess {
            let extNotifName = (logged == 500) ? "com.bhuvan.fitness.widget.water.500" : "com.bhuvan.fitness.widget.water.250"
            CFNotificationCenterPostNotification(center, CFNotificationName(extNotifName as CFString), nil, nil, true)
        }
        WidgetCenter.shared.reloadAllTimelines()
        
        // 3. Animate currentAmountMl (+250 / +500) on Dynamic Island & hold 2.2s, then dismiss unless another tap superseded it
        for activity in Activity<WaterActivityAttributes>.activities {
            var state = activity.content.state
            state.currentAmountMl += logged
            state.amountLogged = logged
            state.isSuccess = true
            let reachedGoal = state.currentAmountMl >= state.targetAmountMl
            state.successText = reachedGoal ? "Goal Reached! 🌟" : "+\(logged) ml logged"
            state.timestamp = effectiveDate
            
            await activity.update(.init(state: state, staleDate: nil))
            
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            if defaults.string(forKey: "activeWaterLogToken") == actionToken {
                await activity.end(nil, dismissalPolicy: .immediate)
                if isMainAppProcess {
                    NotificationCenter.default.post(name: NSNotification.Name("TitanWaterActivityEnded"), object: nil)
                }
            }
        }
        
        return .result()
    }
}

// MARK: - R2: Snooze Water Reminder Intent
public struct SnoozeWaterReminderIntent: LiveActivityIntent {
    public static var title: LocalizedStringResource = "Snooze 15m"
    public static var description: IntentDescription = IntentDescription("Snoozes the water reminder by 15 minutes")
    
    public init() {}
    
    public func perform() async throws -> some IntentResult {
        for activity in Activity<WaterActivityAttributes>.activities {
            var state = activity.content.state
            state.isSnoozed = true
            state.successText = "Snoozed 15m ⏳"
            await activity.update(.init(state: state, staleDate: nil))
            
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            await activity.end(nil, dismissalPolicy: .immediate)
            NotificationCenter.default.post(name: NSNotification.Name("TitanWaterActivityEnded"), object: nil)
        }
        return .result()
    }
}

// MARK: - R3: Workout Set Completion Intent
public struct CompleteSetIntent: LiveActivityIntent {
    public static var title: LocalizedStringResource = "Complete Set"
    public static var description: IntentDescription = IntentDescription("Marks current set done, triggering Lifting then Resting pose")
    
    public init() {}
    
    public func perform() async throws -> some IntentResult {
        for activity in Activity<WorkoutActivityAttributes>.activities {
            var state = activity.content.state
            
            if state.isResting {
                // If already resting and tapped Complete: advance to next set
                state.isResting = false
                state.restEndDate = nil
                state.poseRaw = "idle"
                if state.currentSet < state.totalSets {
                    state.currentSet += 1
                }
            } else {
                // Mark current set complete and start rest
                if state.currentSet < state.totalSets {
                    state.isResting = true
                    state.poseRaw = "resting"
                    let restDuration = state.restSecondsTotal > 0 ? state.restSecondsTotal : 60
                    state.restEndDate = Date().addingTimeInterval(TimeInterval(restDuration))
                } else {
                    // Final set completed!
                    state.isResting = false
                    state.poseRaw = "celebrate"
                }
            }
            
            await activity.update(.init(state: state, staleDate: nil))
        }
        
        let timestamp = Date().timeIntervalSince1970
        let defaults = UserDefaults.standard
        defaults.set("completeSet", forKey: "pendingWorkoutAction")
        defaults.set(timestamp, forKey: "pendingWorkoutActionTimestamp")
        
        if let group = UserDefaults(suiteName: "group.com.titan.fitness") {
            group.set("completeSet", forKey: "pendingWorkoutAction")
            group.set(timestamp, forKey: "pendingWorkoutActionTimestamp")
        }
        
        NotificationCenter.default.post(name: NSNotification.Name("LiveWorkoutActionNotification"), object: nil, userInfo: ["action": "completeSet"])
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        CFNotificationCenterPostNotification(center, CFNotificationName("com.bhuvan.fitness.workout.action" as CFString), nil, nil, true)
        
        return .result()
    }
}

// MARK: - R3: Skip Rest Intent
public struct SkipRestIntent: LiveActivityIntent {
    public static var title: LocalizedStringResource = "Skip Rest"
    public static var description: IntentDescription = IntentDescription("Skips the rest timer countdown")
    
    public init() {}
    
    public func perform() async throws -> some IntentResult {
        for activity in Activity<WorkoutActivityAttributes>.activities {
            var state = activity.content.state
            state.isResting = false
            state.restEndDate = nil
            state.poseRaw = "idle"
            if state.currentSet < state.totalSets {
                state.currentSet += 1
            }
            await activity.update(.init(state: state, staleDate: nil))
        }
        
        let timestamp = Date().timeIntervalSince1970
        let defaults = UserDefaults.standard
        defaults.set("skipRest", forKey: "pendingWorkoutAction")
        defaults.set(timestamp, forKey: "pendingWorkoutActionTimestamp")
        
        if let group = UserDefaults(suiteName: "group.com.titan.fitness") {
            group.set("skipRest", forKey: "pendingWorkoutAction")
            group.set(timestamp, forKey: "pendingWorkoutActionTimestamp")
        }
        
        NotificationCenter.default.post(name: NSNotification.Name("LiveWorkoutActionNotification"), object: nil, userInfo: ["action": "skipRest"])
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        CFNotificationCenterPostNotification(center, CFNotificationName("com.bhuvan.fitness.workout.action" as CFString), nil, nil, true)
        
        return .result()
    }
}

// MARK: - R3: End Workout Intent
public struct EndWorkoutLiveIntent: LiveActivityIntent {
    public static var title: LocalizedStringResource = "End Workout"
    public static var description: IntentDescription = IntentDescription("Ends live workout with 3s summary")
    
    public init() {}
    
    public func perform() async throws -> some IntentResult {
        for activity in Activity<WorkoutActivityAttributes>.activities {
            var state = activity.content.state
            state.isEndingSummary = true
            state.summaryXpEarned = 75
            state.evolutionProgress = 0.65
            state.poseRaw = "celebrate"
            await activity.update(.init(state: state, staleDate: nil))
            
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        
        let timestamp = Date().timeIntervalSince1970
        let defaults = UserDefaults.standard
        defaults.set("endWorkout", forKey: "pendingWorkoutAction")
        defaults.set(timestamp, forKey: "pendingWorkoutActionTimestamp")
        
        if let group = UserDefaults(suiteName: "group.com.titan.fitness") {
            group.set("endWorkout", forKey: "pendingWorkoutAction")
            group.set(timestamp, forKey: "pendingWorkoutActionTimestamp")
        }
        
        NotificationCenter.default.post(name: NSNotification.Name("LiveWorkoutActionNotification"), object: nil, userInfo: ["action": "endWorkout"])
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        CFNotificationCenterPostNotification(center, CFNotificationName("com.bhuvan.fitness.workout.action" as CFString), nil, nil, true)
        
        return .result()
    }
}
