import SwiftUI
import SwiftData

public struct TimelineEntryItem: Identifiable {
    public let id: String
    public let timestamp: Date
    public let title: String
    public let subtitle: String
    public let icon: String
    public let accent: Color
    public let deleteAction: () -> Void
}

public struct TodayTimelineFeed: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WorkoutSession.date, order: .reverse) private var workouts: [WorkoutSession]
    @Query(sort: \WaterLog.timestamp, order: .reverse) private var waterLogs: [WaterLog]
    @Query(sort: \FoodLog.timestamp, order: .reverse) private var foodLogs: [FoodLog]
    @ObservedObject private var hydrationSync = HydrationSyncService.shared
    
    public var onStartFirstSet: () -> Void
    
    public init(onStartFirstSet: @escaping () -> Void) {
        self.onStartFirstSet = onStartFirstSet
    }
    
    private var timelineItems: [TimelineEntryItem] {
        let calendar = Calendar.current
        var list: [TimelineEntryItem] = []
        
        // Today's Workouts
        for w in workouts where calendar.isDateInToday(w.date) && w.isCompleted {
            list.append(
                TimelineEntryItem(
                    id: "workout-\(w.id.uuidString)",
                    timestamp: w.completedAt ?? w.date,
                    title: w.name,
                    subtitle: "\(w.totalSetsCompleted) sets • \(Int(w.totalVolumeKg)) kg volume",
                    icon: "flame.fill",
                    accent: SectionTheme.workouts.accentColor,
                    deleteAction: {
                        modelContext.delete(w)
                        _ = modelContext.safeSave(actionDescription: "deleting workout from timeline")
                    }
                )
            )
        }
        
        // Today's Water (Grouped cleanly into a single entry so feed isn't flooded)
        let todayWater = waterLogs.filter { HydrationSyncService.shared.isDateInEffectiveToday($0.timestamp) }
        let totalWaterToday = todayWater.reduce(0) { $0 + $1.amountMl }
        if totalWaterToday > 0 {
            list.append(
                TimelineEntryItem(
                    id: "water-summary-today",
                    timestamp: todayWater.first?.timestamp ?? HydrationSyncService.shared.effectiveDate,
                    title: "\(totalWaterToday) ml Hydration Logged",
                    subtitle: "\(todayWater.count) drink log\(todayWater.count == 1 ? "" : "s") recorded today",
                    icon: "drop.fill",
                    accent: SectionTheme.hydration.accentColor,
                    deleteAction: {
                        if let last = todayWater.first {
                            modelContext.delete(last)
                            _ = modelContext.safeSave(actionDescription: "deleting timeline water log")
                            HydrationSyncService.shared.refreshFromContext(modelContext)
                        }
                    }
                )
            )
        }
        
        // Today's Meals
        for meal in foodLogs where calendar.isDateInToday(meal.timestamp) {
            list.append(
                TimelineEntryItem(
                    id: "food-\(meal.id.uuidString)",
                    timestamp: meal.timestamp,
                    title: meal.name,
                    subtitle: "\(meal.calories) kcal • \(Int(meal.proteinGrams))g P",
                    icon: "leaf.fill",
                    accent: SectionTheme.nutrition.accentColor,
                    deleteAction: {
                        modelContext.delete(meal)
                        _ = modelContext.safeSave(actionDescription: "deleting meal from timeline")
                    }
                )
            )
        }
        
        return list.sorted { $0.timestamp > $1.timestamp }
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack {
                Text("Today's Activity Feed")
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Spacer()
                Text("\(timelineItems.count) events")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.5))
            }
            .padding(.horizontal, Spacing.xs)
            
            if timelineItems.isEmpty {
                // Friendly animated empty state illustration
                emptyStateCard
            } else {
                VStack(spacing: Spacing.xs) {
                    ForEach(timelineItems) { item in
                        timelineRow(item)
                    }
                }
            }
        }
    }
    
    private var emptyStateCard: some View {
        VStack(spacing: Spacing.sm) {
            ZStack {
                Circle()
                    .fill(SectionTheme.today.accentColor.opacity(0.12))
                    .frame(width: 68, height: 68)
                Image(systemName: "figure.run.circle.fill")
                    .font(.system(size: 38))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [SectionTheme.today.accentColor, SectionTheme.workouts.accentColor],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            .padding(.top, Spacing.xs)
            
            Text("Ready for Day 1?")
                .font(.system(size: 16, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
            
            Text("Your timeline is fresh. Log a hydration sip or smash your first set to fill the Energy Orb.")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.6))
                .multilineTextAlignment(.center)
                .padding(.horizontal, Spacing.md)
            
            Button {
                onStartFirstSet()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "play.fill")
                        .font(.caption.bold())
                    Text("Start Your First Set")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                }
                .padding(.horizontal, Spacing.lg)
                .padding(.vertical, Spacing.xs)
                .background(SectionTheme.today.accentColor)
                .foregroundStyle(.white)
                .clipShape(Capsule())
                .shadow(color: SectionTheme.today.accentColor.opacity(0.4), radius: 8, x: 0, y: 4)
            }
            .padding(.bottom, Spacing.xs)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, Spacing.lg)
        .layeredGlass(accent: SectionTheme.today.accentColor)
    }
    
    private func timelineRow(_ item: TimelineEntryItem) -> some View {
        HStack(spacing: Spacing.sm) {
            ZStack {
                Circle()
                    .fill(item.accent.opacity(0.18))
                    .frame(width: 36, height: 36)
                Image(systemName: item.icon)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(item.accent)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text(item.title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Text(item.subtitle)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.55))
            }
            
            Spacer()
            
            Text(item.timestamp.formatted(date: .omitted, time: .shortened))
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.4))
            
            Button(role: .destructive) {
                withAnimation(.spring(response: 0.35)) {
                    item.deleteAction()
                }
            } label: {
                Image(systemName: "trash")
                    .font(.system(size: 11))
                    .foregroundStyle(Color.white.opacity(0.35))
                    .padding(6)
            }
        }
        .padding(.horizontal, Spacing.md)
        .padding(.vertical, Spacing.xs)
        .layeredGlass(accent: item.accent, cornerRadius: CornerRadius.md, glowIntensity: 0.15)
    }
}

