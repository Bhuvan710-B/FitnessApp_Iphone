import Foundation
import SwiftUI
import SwiftData
import ActivityKit
import WidgetKit

@MainActor
public final class HydrationSyncService: ObservableObject {
    public static let shared = HydrationSyncService()
    
    // Day simulation offset for testing (e.g. +1 for "Pretend it's tomorrow")
    @AppStorage("simulatedDayOffsetDays") public var simulatedDayOffsetDays: Int = 0
    
    @Published public private(set) var todayWaterMl: Int = 0
    @Published public private(set) var dailyTargetMl: Int = 3000
    @Published public private(set) var lastRefreshedDate: Date = Date()
    
    private let calendar = Calendar.autoupdatingCurrent
    private var lastRefreshedDateString: String = ""
    private weak var registeredContext: ModelContext?
    private var pendingObserver: NSObjectProtocol?
    private var endedObserver: NSObjectProtocol?
    
    private init() {
        loadPersistedState()
        setupObservers()
    }
    
    // MARK: - Registered Context & Observers
    public func registerModelContext(_ context: ModelContext) {
        self.registeredContext = context
    }
    
    private func setupObservers() {
        // In-process updates from LiveActivityIntent / Notification buttons
        pendingObserver = NotificationCenter.default.addObserver(
            forName: NSNotification.Name("TitanPendingWaterUpdated"),
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self = self, let ctx = self.registeredContext else { return }
                self.importPendingWaterIfNeeded(in: ctx)
            }
        }
        
        endedObserver = NotificationCenter.default.addObserver(
            forName: NSNotification.Name("TitanWaterActivityEnded"),
            object: nil,
            queue: .main
        ) { _ in
            Task { @MainActor in
                ActivityCoordinator.shared.clearEndedWaterActivity()
            }
        }
        
        // Cross-process Darwin notification (Widget extension <-> Main App)
        let center = CFNotificationCenterGetDarwinNotifyCenter()
        CFNotificationCenterAddObserver(
            center,
            Unmanaged.passUnretained(self).toOpaque(),
            { _, observer, _, _, _ in
                guard let observer = observer else { return }
                let service = Unmanaged<HydrationSyncService>.fromOpaque(observer).takeUnretainedValue()
                Task { @MainActor in
                    guard let ctx = service.registeredContext else { return }
                    service.importPendingWaterIfNeeded(in: ctx)
                }
            },
            "com.bhuvan.fitness.water.logged" as CFString,
            nil,
            .deliverImmediately
        )
        
        CFNotificationCenterAddObserver(
            center,
            Unmanaged.passUnretained(self).toOpaque(),
            { _, observer, name, _, _ in
                guard let observer = observer else { return }
                let service = Unmanaged<HydrationSyncService>.fromOpaque(observer).takeUnretainedValue()
                let notifName = (name?.rawValue as String?) ?? ""
                let fallbackAmount = notifName.hasSuffix(".500") ? 500 : 250
                Task { @MainActor in
                    guard let ctx = service.registeredContext else { return }
                    if !service.importPendingWaterIfNeeded(in: ctx) {
                        service.logWater(amount: fallbackAmount, in: ctx)
                    }
                }
            },
            "com.bhuvan.fitness.widget.water.250" as CFString,
            nil,
            .deliverImmediately
        )
        
        CFNotificationCenterAddObserver(
            center,
            Unmanaged.passUnretained(self).toOpaque(),
            { _, observer, name, _, _ in
                guard let observer = observer else { return }
                let service = Unmanaged<HydrationSyncService>.fromOpaque(observer).takeUnretainedValue()
                let notifName = (name?.rawValue as String?) ?? ""
                let fallbackAmount = notifName.hasSuffix(".500") ? 500 : 250
                Task { @MainActor in
                    guard let ctx = service.registeredContext else { return }
                    if !service.importPendingWaterIfNeeded(in: ctx) {
                        service.logWater(amount: fallbackAmount, in: ctx)
                    }
                }
            },
            "com.bhuvan.fitness.widget.water.500" as CFString,
            nil,
            .deliverImmediately
        )
    }
    
    // MARK: - Effective Date
    /// The date Titan considers "today", taking into account any simulated date offset.
    public var effectiveDate: Date {
        if simulatedDayOffsetDays != 0 {
            return calendar.date(byAdding: .day, value: simulatedDayOffsetDays, to: Date()) ?? Date()
        }
        return Date()
    }
    
    public var effectiveDateString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: effectiveDate)
    }
    
    public var effectiveDateFormatted: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: effectiveDate)
    }
    
    public var todayProgressPercent: Int {
        guard dailyTargetMl > 0 else { return 0 }
        return min(100, Int((Double(todayWaterMl) / Double(dailyTargetMl)) * 100.0))
    }
    
    public func isDateInEffectiveToday(_ date: Date) -> Bool {
        calendar.isDate(date, inSameDayAs: effectiveDate)
    }
    
    // MARK: - State Refresh & Database Query
    @discardableResult
    public func importPendingWaterIfNeeded(in context: ModelContext) -> Bool {
        self.registeredContext = context
        var totalImported = 0
        
        let defaults = UserDefaults.standard
        let pending = defaults.integer(forKey: "pendingWaterMl")
        if pending > 0 {
            defaults.set(0, forKey: "pendingWaterMl")
            totalImported += pending
        }
        
        if let groupDefaults = UserDefaults(suiteName: "group.com.titan.fitness") {
            let groupPending = groupDefaults.integer(forKey: "pendingWaterMl")
            if groupPending > 0 {
                groupDefaults.set(0, forKey: "pendingWaterMl")
                totalImported += groupPending
            }
        }
        
        guard totalImported > 0 else { return false }
        
        let clamped = max(25, min(10000, totalImported))
        let entry = WaterLog(amountMl: clamped, timestamp: effectiveDate)
        context.insert(entry)
        _ = context.safeSave(actionDescription: "importing water from Dynamic Island")
        
        // Update in-app state without bouncing back to the Island while LogWaterIntent animates/dismisses
        refreshFromContext(context, syncToIsland: false)
        
        let toneString = defaults.string(forKey: "emberPersonalityTone") ?? "Encouraging"
        let tone = PersonalityTone(rawValue: toneString) ?? .encouraging
        let reaction = EmberReactionService.shared.reactToWater(
            amountMl: clamped,
            totalToday: todayWaterMl,
            target: dailyTargetMl,
            tone: tone
        )
        AppFeedbackService.shared.showUndo("+\(clamped) ml • \(reaction)") {
            context.delete(entry)
            _ = context.safeSave(actionDescription: "undoing Dynamic Island water")
            self.refreshFromContext(context)
        }
        NotificationCenter.default.post(name: NSNotification.Name("TitanWaterLoggedNotification"), object: nil)
        return true
    }
    
    public func resolveFreshTodayTotals() -> (currentMl: Int, targetMl: Int) {
        if lastRefreshedDateString != effectiveDateString {
            todayWaterMl = 0
            lastRefreshedDateString = effectiveDateString
            persistState()
            ActivityCoordinator.shared.cleanStalePreviousDayActivities()
            NotificationCenter.default.post(name: NSNotification.Name("TitanDailyTransitionOccurred"), object: nil)
        }
        if let ctx = registeredContext {
            _ = importPendingWaterIfNeeded(in: ctx)
            refreshFromContext(ctx, syncToIsland: false)
        }
        return (todayWaterMl, dailyTargetMl)
    }
    
    public func refreshFromContext(_ context: ModelContext, syncToIsland: Bool = true) {
        self.registeredContext = context
        
        // 1. Fetch user's configured water target
        let profileDescriptor = FetchDescriptor<UserProfile>()
        if let profiles = try? context.fetch(profileDescriptor), let profile = profiles.first {
            if profile.dailyWaterTargetMl > 0 {
                self.dailyTargetMl = profile.dailyWaterTargetMl
            }
        }
        
        // 2. Fetch all water logs and filter precisely for effective today
        let waterDescriptor = FetchDescriptor<WaterLog>(sortBy: [SortDescriptor(\.timestamp, order: .reverse)])
        let allWaterLogs = (try? context.fetch(waterDescriptor)) ?? []
        
        let todayLogs = allWaterLogs.filter { isDateInEffectiveToday($0.timestamp) }
        let freshTotal = todayLogs.reduce(0) { $0 + $1.amountMl }
        
        self.todayWaterMl = freshTotal
        self.lastRefreshedDate = effectiveDate
        self.lastRefreshedDateString = effectiveDateString
        
        if todayLogs.isEmpty {
            let ts = UserDefaults.standard.double(forKey: "lastWaterLogTimestamp")
            if ts > 0 {
                let recordedDate = Date(timeIntervalSince1970: ts)
                let startOfTomorrow = Calendar.current.date(byAdding: .day, value: 1, to: Calendar.current.startOfDay(for: effectiveDate)) ?? effectiveDate
                if isDateInEffectiveToday(recordedDate) || recordedDate >= startOfTomorrow {
                    UserDefaults.standard.removeObject(forKey: "lastWaterLogTimestamp")
                }
            }
        }
        
        // 3. Persist fresh state to UserDefaults and WidgetKit timelines
        persistState()
        
        // 4. Enforce Island synchronization:
        // Any Island running from a previous day must be ended immediately.
        ActivityCoordinator.shared.cleanStalePreviousDayActivities()
        
        // If an Island is active for today, push the fresh numbers to it (when change originated in-app)
        if syncToIsland {
            ActivityCoordinator.shared.updateWaterReminder(currentMl: freshTotal, targetMl: dailyTargetMl)
        }
    }
    
    // MARK: - Logging Water (In-App)
    public func logWaterInRegisteredContext(amount: Int) {
        guard let ctx = registeredContext else { return }
        logWater(amount: amount, in: ctx)
    }
    
    public func logWater(amount: Int, in context: ModelContext) {
        self.registeredContext = context
        let clamped = max(25, min(5000, amount))
        let entry = WaterLog(amountMl: clamped, timestamp: effectiveDate)
        context.insert(entry)
        if context.safeSave(actionDescription: "logging \(clamped) ml of water") {
            UserDefaults.standard.set(effectiveDate.timeIntervalSince1970, forKey: "lastWaterLogTimestamp")
            let toneString = UserDefaults.standard.string(forKey: "emberPersonalityTone") ?? "Encouraging"
            let tone = PersonalityTone(rawValue: toneString) ?? .encouraging
            
            refreshFromContext(context)
            
            let reaction = EmberReactionService.shared.reactToWater(
                amountMl: clamped,
                totalToday: todayWaterMl,
                target: dailyTargetMl,
                tone: tone
            )
            AppFeedbackService.shared.showUndo("+\(clamped) ml • \(reaction)") {
                context.delete(entry)
                _ = context.safeSave(actionDescription: "undoing water log")
                self.refreshFromContext(context)
            }
            NotificationCenter.default.post(name: NSNotification.Name("TitanWaterLoggedNotification"), object: nil)
        }
    }
    
    // MARK: - Day Rollover & Simulation
    public func setSimulatedDayOffset(_ offset: Int, context: ModelContext?) {
        self.simulatedDayOffsetDays = offset
        if let ctx = context {
            self.registeredContext = ctx
        }
        
        // When flipping days, end any existing hydration Island so yesterday's data vanishes
        ActivityCoordinator.shared.cleanStalePreviousDayActivities()
        
        if let context = context ?? registeredContext {
            refreshFromContext(context)
        } else {
            todayWaterMl = 0
            lastRefreshedDateString = effectiveDateString
            persistState()
        }
        
        NotificationCenter.default.post(name: NSNotification.Name("TitanDailyTransitionOccurred"), object: nil)
    }
    
    public func handleDayRollover(context: ModelContext? = nil) {
        if let ctx = context {
            self.registeredContext = ctx
        }
        // Enforce cleanup of any leftover activities
        ActivityCoordinator.shared.cleanStalePreviousDayActivities()
        
        if let context = context ?? registeredContext {
            refreshFromContext(context)
        } else {
            todayWaterMl = 0
            lastRefreshedDateString = effectiveDateString
            persistState()
        }
        NotificationCenter.default.post(name: NSNotification.Name("TitanDailyTransitionOccurred"), object: nil)
    }
    
    // MARK: - Persistence Helpers
    private func persistState() {
        let defaults = UserDefaults.standard
        defaults.set(todayWaterMl, forKey: "todayWaterLoggedMl")
        defaults.set(dailyTargetMl, forKey: "dailyWaterTargetMl")
        defaults.set(effectiveDateString, forKey: "lastHydrationDateString")
        
        if let group = UserDefaults(suiteName: "group.com.titan.fitness") {
            group.set(todayWaterMl, forKey: "todayWaterLoggedMl")
            group.set(dailyTargetMl, forKey: "dailyWaterTargetMl")
            group.set(effectiveDateString, forKey: "lastHydrationDateString")
        }
        
        WidgetCenter.shared.reloadAllTimelines()
    }
    
    private func loadPersistedState() {
        let defaults = UserDefaults.standard
        let currentDay = effectiveDateString
        self.lastRefreshedDateString = currentDay
        
        let savedDate = defaults.string(forKey: "lastHydrationDateString") ?? ""
        if savedDate == currentDay {
            todayWaterMl = defaults.integer(forKey: "todayWaterLoggedMl")
        } else {
            // New day detected on launch: reset today total
            todayWaterMl = 0
            defaults.set(0, forKey: "todayWaterLoggedMl")
            defaults.set(currentDay, forKey: "lastHydrationDateString")
        }
        
        let target = defaults.integer(forKey: "dailyWaterTargetMl")
        dailyTargetMl = target > 0 ? target : 3000
    }
}
