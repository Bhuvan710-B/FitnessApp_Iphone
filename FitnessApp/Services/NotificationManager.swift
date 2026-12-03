import Foundation
import UserNotifications
import UIKit

@MainActor
public final class NotificationManager: NSObject, ObservableObject, UNUserNotificationCenterDelegate {
    public static let shared = NotificationManager()
    
    @Published public private(set) var isAuthorized: Bool = false
    @Published public var reminderIntervalMinutes: Int {
        didSet {
            UserDefaults.standard.set(reminderIntervalMinutes, forKey: "hydrationReminderIntervalMinutes")
        }
    }
    @Published public var isRemindersEnabled: Bool {
        didSet {
            UserDefaults.standard.set(isRemindersEnabled, forKey: "hydrationRemindersEnabled")
        }
    }
    @Published public var testCountdownSeconds: Int? = nil
    
    public static let categoryWaterReminder = "TITAN_WATER_REMINDER"
    public static let categoryDailyCheckin = "TITAN_DAILY_CHECKIN"
    public static let actionDrank250ml = "ACTION_DRANK_250ML"
    public static let actionSnooze15m = "ACTION_SNOOZE_15M"
    
    public var onWaterLoggedFromNotification: ((Int) -> Void)?
    private var testTimer: Timer?
    private var recurringScheduleTimer: Timer?
    private var backgroundTaskId: UIBackgroundTaskIdentifier = .invalid
    
    private override init() {
        let defaults = UserDefaults.standard
        let storedInterval = defaults.integer(forKey: "hydrationReminderIntervalMinutes")
        self.reminderIntervalMinutes = storedInterval > 0 ? storedInterval : 60
        if defaults.object(forKey: "hydrationRemindersEnabled") != nil {
            self.isRemindersEnabled = defaults.bool(forKey: "hydrationRemindersEnabled")
        } else {
            self.isRemindersEnabled = true
        }
        super.init()
        UNUserNotificationCenter.current().delegate = self
        checkAuthorization()
    }
    
    public func requestAuthorization() async -> Bool {
        do {
            let granted = try await UNUserNotificationCenter.current().requestAuthorization(
                options: [.alert, .sound, .badge]
            )
            self.isAuthorized = granted
            if granted {
                registerNotificationCategories()
            }
            return granted
        } catch {
            print("[Notifications] Auth error: \(error.localizedDescription)")
            self.isAuthorized = false
            return false
        }
    }
    
    public func checkAuthorization() {
        UNUserNotificationCenter.current().getNotificationSettings { settings in
            Task { @MainActor in
                #if targetEnvironment(simulator)
                self.isAuthorized = true
                #else
                self.isAuthorized = (settings.authorizationStatus == .authorized)
                #endif
            }
        }
    }
    
    private func registerNotificationCategories() {
        let drankAction = UNNotificationAction(
            identifier: Self.actionDrank250ml,
            title: "💧 +250ml Drank",
            options: [.foreground]
        )
        
        let snoozeAction = UNNotificationAction(
            identifier: Self.actionSnooze15m,
            title: "⏰ Snooze 15m",
            options: []
        )
        
        let waterCategory = UNNotificationCategory(
            identifier: Self.categoryWaterReminder,
            actions: [drankAction, snoozeAction],
            intentIdentifiers: [],
            options: []
        )
        
        let checkinCategory = UNNotificationCategory(
            identifier: Self.categoryDailyCheckin,
            actions: [drankAction],
            intentIdentifiers: [],
            options: []
        )
        
        UNUserNotificationCenter.current().setNotificationCategories([waterCategory, checkinCategory])
    }
    
    // MARK: - User-Configured Recurring Water Reminders
    public func updateHydrationReminderSchedule(intervalMinutes: Int) {
        self.reminderIntervalMinutes = intervalMinutes
        recurringScheduleTimer?.invalidate()
        recurringScheduleTimer = nil
        
        guard isRemindersEnabled else {
            cancelHydrationReminders()
            return
        }
        
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["water_recurring_reminder"])
        
        let content = UNMutableNotificationContent()
        content.title = "Hydration Check-in 💧"
        content.body = "Give Ember a sip to keep glowing!"
        content.sound = .default
        content.categoryIdentifier = Self.categoryWaterReminder
        
        let seconds = TimeInterval(max(60, intervalMinutes * 60))
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: true)
        let req = UNNotificationRequest(identifier: "water_recurring_reminder", content: content, trigger: trigger)
        center.add(req) { error in
            if let error = error {
                print("[Notifications] Error scheduling recurring water reminder: \(error)")
            }
        }
        
        // Active timer: fires Dynamic Island automatically when schedule triggers
        recurringScheduleTimer = Timer.scheduledTimer(withTimeInterval: seconds, repeats: true) { [weak self] _ in
            Task { @MainActor in
                ActivityCoordinator.shared.fireWaterReminder(
                    message: "Give Ember a sip to keep glowing!"
                )
            }
        }
    }
    
    public func cancelHydrationReminders() {
        recurringScheduleTimer?.invalidate()
        recurringScheduleTimer = nil
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ["water_recurring_reminder", "water_test_reminder"])
    }
    
    // MARK: - Real-Time Instant Testing (e.g. 5 seconds)
    public func triggerTestWaterReminder(delaySeconds: Int = 5, currentMl: Int? = nil, targetMl: Int? = nil) {
        Task {
            if !isAuthorized {
                _ = await requestAuthorization()
            }
            
            let center = UNUserNotificationCenter.current()
            center.removePendingNotificationRequests(withIdentifiers: ["water_test_reminder"])
            
            let content = UNMutableNotificationContent()
            content.title = "Hydration Nudge 💧"
            content.body = "Give Ember a sip to keep glowing!"
            content.sound = .default
            content.categoryIdentifier = Self.categoryWaterReminder
            
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: TimeInterval(max(1, delaySeconds)), repeats: false)
            let req = UNNotificationRequest(identifier: "water_test_reminder", content: content, trigger: trigger)
            try? await center.add(req)
            
            // Begin background task so countdown and Live Activity activation proceed even if user backgrounds app
            await MainActor.run {
                if self.backgroundTaskId != .invalid {
                    UIApplication.shared.endBackgroundTask(self.backgroundTaskId)
                    self.backgroundTaskId = .invalid
                }
                self.backgroundTaskId = UIApplication.shared.beginBackgroundTask(withName: "WaterReminderTest") {
                    UIApplication.shared.endBackgroundTask(self.backgroundTaskId)
                    self.backgroundTaskId = .invalid
                }
                
                self.testCountdownSeconds = delaySeconds
                self.testTimer?.invalidate()
                self.testTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] timer in
                    Task { @MainActor [weak self] in
                        guard let self = self else { return }
                        if let current = self.testCountdownSeconds, current > 1 {
                            self.testCountdownSeconds = current - 1
                        } else {
                            self.testCountdownSeconds = nil
                            timer.invalidate()
                            // Direct activation of Dynamic Island with today's real values
                            ActivityCoordinator.shared.fireWaterReminder(
                                currentMl: currentMl,
                                targetMl: targetMl,
                                message: "Give Ember a sip to keep glowing!",
                                force: true
                            )
                            if self.backgroundTaskId != .invalid {
                                UIApplication.shared.endBackgroundTask(self.backgroundTaskId)
                                self.backgroundTaskId = .invalid
                            }
                        }
                    }
                }
            }
        }
    }
    
    // MARK: - Adaptive Hydration Scheduling
    public func scheduleAdaptiveHydrationReminders(currentMl: Int, targetMl: Int) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: ["adaptive_h1", "adaptive_h2", "adaptive_h3"])
        
        guard targetMl > 0 else { return }
        let progress = Double(currentMl) / Double(targetMl)
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: Date())
        let expectedProgress = min(1.0, max(0.1, Double(hour - 7) / 14.0))
        
        // If behind pace, schedule sooner (45 min interval), else standard (90 min)
        let intervalSecs: TimeInterval = (progress < expectedProgress - 0.15) ? (45 * 60) : (90 * 60)
        
        let content = UNMutableNotificationContent()
        content.title = "Hydration Nudge 🌊"
        content.body = (progress < expectedProgress - 0.15)
            ? "You're slightly behind your pace! Drink a 250ml glass to catch up."
            : "Time for a sip! Keep your muscles and energy orb fueled."
        content.sound = .default
        content.categoryIdentifier = Self.categoryWaterReminder
        
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: intervalSecs, repeats: false)
        let req = UNNotificationRequest(identifier: "adaptive_h1", content: content, trigger: trigger)
        center.add(req)
        
        // Also schedule evening daily check-in (8:30 PM)
        scheduleEveningCheckIn()
    }
    
    // MARK: - Daily Evening Check-in
    public func scheduleEveningCheckIn() {
        var dateComponents = DateComponents()
        dateComponents.hour = 20
        dateComponents.minute = 30
        
        let content = UNMutableNotificationContent()
        content.title = "Titan Evening Pulse ✨"
        content.body = "Check your Energy Orb and wrap up any remaining sets or hydration goals before bed."
        content.sound = .default
        content.categoryIdentifier = Self.categoryDailyCheckin
        
        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let req = UNNotificationRequest(identifier: "evening_checkin", content: content, trigger: trigger)
        UNUserNotificationCenter.current().add(req)
    }
    
    // MARK: - UNUserNotificationCenterDelegate
    public nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        Task { @MainActor in
            ActivityCoordinator.shared.fireWaterReminder(
                message: notification.request.content.body
            )
        }
        completionHandler([.banner, .sound])
    }
    
    public nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        if response.actionIdentifier == Self.actionDrank250ml {
            Task { @MainActor in
                if let handler = self.onWaterLoggedFromNotification {
                    handler(250)
                } else {
                    HydrationSyncService.shared.logWaterInRegisteredContext(amount: 250)
                }
            }
        } else if response.actionIdentifier == UNNotificationDefaultActionIdentifier {
            Task { @MainActor in
                ActivityCoordinator.shared.fireWaterReminder(
                    message: response.notification.request.content.body,
                    force: true
                )
            }
        }
        completionHandler()
    }
}
