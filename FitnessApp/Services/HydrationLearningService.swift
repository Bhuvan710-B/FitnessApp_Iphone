import Foundation
import SwiftData
import SwiftUI

@MainActor
public final class HydrationLearningService: ObservableObject {
    public static let shared = HydrationLearningService()
    
    @Published public private(set) var learnedPeakHours: [Int] = [9, 13, 17]
    @Published public private(set) var averageGapMinutes: Int = 120
    @Published public private(set) var habitSummary: String = "Learning your daily rhythm"
    
    private let calendar = Calendar.current
    
    private init() {
        loadLearnedHabits()
    }
    
    public func analyzeHabits(from logs: [WaterLog]) {
        guard !logs.isEmpty else {
            habitSummary = "Log water to teach Ember your routine"
            return
        }
        
        // 1. Group by hour of day (0-23)
        var hourCounts: [Int: Int] = [:]
        for log in logs {
            let hour = calendar.component(.hour, from: log.timestamp)
            hourCounts[hour, default: 0] += 1
        }
        
        let topHours = hourCounts.sorted { $0.value > $1.value }.prefix(3).map { $0.key }.sorted()
        if !topHours.isEmpty {
            self.learnedPeakHours = topHours
        }
        
        // 2. Average gap between logs on same day
        let sortedLogs = logs.sorted { $0.timestamp < $1.timestamp }
        var gaps: [TimeInterval] = []
        for i in 1..<sortedLogs.count {
            let prev = sortedLogs[i - 1]
            let curr = sortedLogs[i]
            if calendar.isDate(prev.timestamp, inSameDayAs: curr.timestamp) {
                let diff = curr.timestamp.timeIntervalSince(prev.timestamp)
                if diff > 15 * 60 && diff < 6 * 3600 { // between 15 mins and 6 hours
                    gaps.append(diff)
                }
            }
        }
        
        if !gaps.isEmpty {
            let avgSeconds = gaps.reduce(0, +) / Double(gaps.count)
            self.averageGapMinutes = max(45, Int(avgSeconds / 60))
        }
        
        // 3. Human readable format
        let hourStrings = learnedPeakHours.map { hour -> String in
            let date = calendar.date(bySettingHour: hour, minute: 0, second: 0, of: Date()) ?? Date()
            let formatter = DateFormatter()
            formatter.dateFormat = "h a"
            return formatter.string(from: date)
        }
        
        self.habitSummary = "Peak times: \(hourStrings.joined(separator: ", ")) • ~\(averageGapMinutes)m between sips"
        persistLearnedHabits()
    }
    
    /// Evaluates whether a scheduled or recurring reminder should be skipped
    public func shouldSkipReminder(
        currentMl: Int,
        targetMl: Int,
        lastLogDate: Date?
    ) -> (shouldSkip: Bool, reason: String) {
        // Condition A: Daily Goal already reached
        if currentMl >= targetMl && targetMl > 0 {
            return (true, "Daily goal of \(targetMl) ml reached! Resting hydration alerts.")
        }
        
        // Condition B: User logged water within the last 60 minutes on effective today
        if let lastLog = lastLogDate, HydrationSyncService.shared.isDateInEffectiveToday(lastLog) {
            let minutesSinceLast = Int(HydrationSyncService.shared.effectiveDate.timeIntervalSince(lastLog) / 60)
            if minutesSinceLast >= 0 && minutesSinceLast < 60 {
                return (true, "Logged \(minutesSinceLast)m ago. Giving Ember time to absorb.")
            }
        }
        
        return (false, "Ready for next reminder")
    }
    
    private func persistLearnedHabits() {
        let defaults = UserDefaults.standard
        defaults.set(learnedPeakHours, forKey: "learnedPeakHours")
        defaults.set(averageGapMinutes, forKey: "learnedAverageGapMinutes")
        defaults.set(habitSummary, forKey: "learnedHabitSummary")
    }
    
    private func loadLearnedHabits() {
        let defaults = UserDefaults.standard
        if let hours = defaults.array(forKey: "learnedPeakHours") as? [Int], !hours.isEmpty {
            self.learnedPeakHours = hours
        }
        let gap = defaults.integer(forKey: "learnedAverageGapMinutes")
        if gap > 0 {
            self.averageGapMinutes = gap
        }
        if let summary = defaults.string(forKey: "learnedHabitSummary"), !summary.isEmpty {
            self.habitSummary = summary
        }
    }
}
