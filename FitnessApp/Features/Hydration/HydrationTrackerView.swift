import SwiftUI
import SwiftData

public struct HydrationTrackerView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WaterLog.timestamp, order: .reverse) private var waterLogs: [WaterLog]
    @Query private var userProfiles: [UserProfile]
    
    @ObservedObject private var notificationManager = NotificationManager.shared
    @ObservedObject private var hydrationSync = HydrationSyncService.shared
    
    private var userProfile: UserProfile {
        userProfiles.first ?? UserProfile()
    }
    
    private var todayWaterEntries: [WaterLog] {
        waterLogs.filter { HydrationSyncService.shared.isDateInEffectiveToday($0.timestamp) }
    }
    
    private var totalTodayMl: Int {
        todayWaterEntries.reduce(0) { $0 + $1.amountMl }
    }
    
    public init() {}
    
    public var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: Spacing.xl) {
                        // Full-Screen / Hero Tilt-Responsive Water Vessel
                        TiltResponsiveWaterView(
                            currentMl: totalTodayMl,
                            targetMl: userProfile.dailyWaterTargetMl
                        ) { amount in
                            logWater(amount: amount)
                        }
                        
                        // Full Body Anatomical Hydration Satiation
                        FullBodyHydrationView(
                            currentMl: Double(totalTodayMl),
                            goalMl: Double(userProfile.dailyWaterTargetMl)
                        )
                        
                        // Smart Hydration Island Alerts & Schedule Card
                        hydrationAlertsCard
                            .id("hydrationAlertsCard")
                        
                        // Adaptive Pacing Nudge Card
                        adaptivePacingCard
                        
                        // Today's Water Log History
                        todayLogsSection
                    }
                    .padding(.horizontal, Spacing.md)
                    .padding(.top, Spacing.xs)
                    .padding(.bottom, 96)
                }
                .scrollIndicators(.hidden)
                .navigationTitle("Hydration Engine")
                .onAppear {
                    if ProcessInfo.processInfo.arguments.contains("-scrollToAlerts") {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            withAnimation {
                                proxy.scrollTo("hydrationAlertsCard", anchor: .center)
                            }
                        }
                    }
                }
            }
        }
    }
    
    private var hydrationAlertsCard: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            if !notificationManager.isAuthorized {
                // When notifications are not yet allowed, show explicit Allow Notification prompt
                HStack(spacing: 12) {
                    Image(systemName: "bell.badge.fill")
                        .font(.system(size: 20))
                        .foregroundStyle(SectionTheme.hydration.accentColor)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Hydration Notifications")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text("Allow notifications so Ember can remind you to stay hydrated.")
                            .font(.system(size: 11, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.65))
                    }
                }
                
                Button {
                    Task {
                        let granted = await notificationManager.requestAuthorization()
                        if granted {
                            notificationManager.isRemindersEnabled = true
                            notificationManager.updateHydrationReminderSchedule(intervalMinutes: 60)
                        } else {
                            if let url = URL(string: UIApplication.openSettingsURLString) {
                                await UIApplication.shared.open(url)
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "bell.fill")
                        Text("Allow Notifications")
                    }
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(SectionTheme.hydration.accentColor, in: Capsule())
                }
                .padding(.top, 4)
            } else {
                // When allowed, show clean interval schedule pills
                HStack {
                    HStack(spacing: 6) {
                        Image(systemName: "bell.badge.fill")
                            .foregroundStyle(SectionTheme.hydration.accentColor)
                        Text("HYDRATION REMINDERS")
                            .font(.system(size: 11, weight: .black, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.8))
                    }
                    Spacer()
                    Text(notificationManager.isRemindersEnabled ? "Every \(notificationManager.reminderIntervalMinutes)m" : "Off")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(notificationManager.isRemindersEnabled ? SectionTheme.hydration.accentColor : Color.white.opacity(0.4))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.white.opacity(0.06), in: Capsule())
                }
                
                Text("Ember pings your Dynamic Island automatically at this interval until you tap drink or snooze.")
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.65))
                
                // Interval selector pills: Off, 30m, 1hr, 90m, 2hr
                HStack(spacing: 6) {
                    let options: [(label: String, mins: Int)] = [
                        ("Off", 0),
                        ("30m", 30),
                        ("1hr", 60),
                        ("90m", 90),
                        ("2hr", 120)
                    ]
                    ForEach(options, id: \.mins) { item in
                        let isSelected = item.mins == 0
                            ? !notificationManager.isRemindersEnabled
                            : (notificationManager.isRemindersEnabled && notificationManager.reminderIntervalMinutes == item.mins)
                        
                        Button {
                            if item.mins == 0 {
                                notificationManager.isRemindersEnabled = false
                                notificationManager.cancelHydrationReminders()
                            } else {
                                notificationManager.isRemindersEnabled = true
                                notificationManager.updateHydrationReminderSchedule(intervalMinutes: item.mins)
                            }
                        } label: {
                            Text(item.label)
                                .font(.system(size: 12, weight: isSelected ? .black : .medium, design: .rounded))
                                .foregroundStyle(isSelected ? .black : .white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(
                                    Capsule().fill(isSelected ? SectionTheme.hydration.accentColor : Color.white.opacity(0.08))
                                )
                        }
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .padding(Spacing.md)
        .layeredGlass(accent: SectionTheme.hydration.accentColor, cornerRadius: CornerRadius.md)
    }
    
    private var adaptivePacingCard: some View {
        let calendar = Calendar.current
        let hour = calendar.component(.hour, from: Date())
        let expectedRatio = min(1.0, max(0.1, Double(hour - 7) / 14.0)) // 7 AM to 9 PM
        let actualRatio = Double(totalTodayMl) / Double(max(1, userProfile.dailyWaterTargetMl))
        let isBehindPace = actualRatio < (expectedRatio - 0.15)
        
        let windows = [
            (title: "Morning Kick", time: "7A–11A", target: 750, active: hour >= 7 && hour < 11),
            (title: "Peak Burn", time: "11A–3P", target: 1000, active: hour >= 11 && hour < 15),
            (title: "Sustain", time: "3P–7P", target: 750, active: hour >= 15 && hour < 19),
            (title: "Wind Down", time: "7P–10P", target: 500, active: hour >= 19 || hour < 7)
        ]
        
        return VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: isBehindPace ? "bolt.trianglebadge.exclamationmark.fill" : "sparkles")
                        .foregroundStyle(isBehindPace ? Color.orange : SectionTheme.hydration.accentColor)
                    Text("CHRONOLOGICAL PACING")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.8))
                }
                Spacer()
                Text(isBehindPace ? "Needs Catchup" : "Optimal Pace")
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(isBehindPace ? Color.orange : Color(hex: "#73F233"))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background((isBehindPace ? Color.orange : Color(hex: "#73F233")).opacity(0.15))
                    .clipShape(Capsule())
            }
            
            // 4 Chronological Windows
            HStack(spacing: 8) {
                ForEach(0..<windows.count, id: \.self) { idx in
                    let win = windows[idx]
                    VStack(spacing: 4) {
                        Text(win.time)
                            .font(.system(size: 9, weight: .bold, design: .monospaced))
                            .foregroundStyle(win.active ? Color.white : Color.white.opacity(0.4))
                        Text("\(win.target)ml")
                            .font(.system(size: 11, weight: .black, design: .rounded))
                            .foregroundStyle(win.active ? SectionTheme.hydration.accentColor : Color.white.opacity(0.6))
                        
                        Circle()
                            .fill(win.active ? SectionTheme.hydration.accentColor : Color.white.opacity(0.15))
                            .frame(width: 5, height: 5)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(win.active ? SectionTheme.hydration.accentColor.opacity(0.18) : Color.white.opacity(0.04))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(win.active ? SectionTheme.hydration.accentColor.opacity(0.4) : Color.white.opacity(0.06), lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
            }
            
            // Electrolyte & Cellular Saturation note
            HStack(spacing: 10) {
                Image(systemName: "cellularbars")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(SectionTheme.hydration.accentColor)
                
                Text(isBehindPace ? "Cellular pressure dropped. Add 350ml fluid + sodium pinch to restore peak power output." : "Electrolyte homeostasis locked in. Blood viscosity and kidney clearance rate are nominal.")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.7))
                    .lineLimit(2)
            }
            .padding(.top, 2)
        }
        .padding(Spacing.md)
        .layeredGlass(accent: SectionTheme.hydration.accentColor, cornerRadius: CornerRadius.md)
    }
    
    private var todayLogsSection: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            HStack {
                Text("Today's Sips (\(todayWaterEntries.count))")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Spacer()
                if let last = todayWaterEntries.first {
                    Button("Undo Last") {
                        let context = modelContext
                        let amount = last.amountMl
                        let time = last.timestamp
                        modelContext.delete(last)
                        if modelContext.safeSave(actionDescription: "undoing last sip") {
                            HydrationSyncService.shared.refreshFromContext(modelContext)
                        }
                        AppFeedbackService.shared.showUndo("Removed \(amount) ml") {
                            let restored = WaterLog(amountMl: amount, timestamp: time)
                            context.insert(restored)
                            if context.safeSave(actionDescription: "restoring water sip") {
                                HydrationSyncService.shared.refreshFromContext(context)
                            }
                        }
                    }
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.6))
                }
            }
            
            if todayWaterEntries.isEmpty {
                Text("No drinks recorded yet today.")
                    .font(.system(size: 12, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.4))
                    .padding(.vertical, 8)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(todayWaterEntries) { entry in
                            HStack(spacing: 6) {
                                Image(systemName: "drop.fill")
                                    .font(.system(size: 10))
                                    .foregroundStyle(SectionTheme.hydration.accentColor)
                                Text("+\(entry.amountMl)ml")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                Text(entry.timestamp.formatted(date: .omitted, time: .shortened))
                                    .font(.system(size: 10, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.45))
                                
                                Button {
                                    let context = modelContext
                                    let amount = entry.amountMl
                                    let time = entry.timestamp
                                    modelContext.delete(entry)
                                    if modelContext.safeSave(actionDescription: "deleting sip") {
                                        HydrationSyncService.shared.refreshFromContext(modelContext)
                                    }
                                    AppFeedbackService.shared.showUndo("Removed \(amount) ml") {
                                        let restored = WaterLog(amountMl: amount, timestamp: time)
                                        context.insert(restored)
                                        if context.safeSave(actionDescription: "restoring water sip") {
                                            HydrationSyncService.shared.refreshFromContext(context)
                                        }
                                    }
                                } label: {
                                    Image(systemName: "xmark")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(Color.white.opacity(0.45))
                                        .padding(6)
                                        .contentShape(Rectangle())
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 7)
                            .background(Color.white.opacity(0.06), in: Capsule())
                            .overlay(Capsule().stroke(Color.white.opacity(0.08), lineWidth: 1))
                        }
                    }
                }
            }
        }
        .padding(Spacing.md)
        .layeredGlass(accent: SectionTheme.hydration.accentColor, cornerRadius: CornerRadius.md)
    }
    
    private func logWater(amount: Int) {
        // Sanity clamping & full bidirectional sync (App <-> Dynamic Island <-> Widgets)
        let clamped = max(25, min(5000, amount))
        HydrationSyncService.shared.logWater(amount: clamped, in: modelContext)
        HapticFeedbackManager.shared.success()
    }
}
