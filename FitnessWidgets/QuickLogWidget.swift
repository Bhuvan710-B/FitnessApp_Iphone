import WidgetKit
import SwiftUI

public struct QuickLogProvider: TimelineProvider {
    public init() {}
    
    private func currentTodayWaterMl() -> Int {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let todayKey = formatter.string(from: Date())
        
        if let group = UserDefaults(suiteName: "group.com.titan.fitness"),
           group.string(forKey: "lastHydrationDateString") == todayKey {
            return group.integer(forKey: "todayWaterLoggedMl")
        }
        
        let standard = UserDefaults.standard
        if standard.string(forKey: "lastHydrationDateString") == todayKey {
            return standard.integer(forKey: "todayWaterLoggedMl")
        }
        
        return 0
    }
    
    public func placeholder(in context: Context) -> QuickLogEntry {
        QuickLogEntry(date: Date(), waterMl: 0, setsDone: 0)
    }
    
    public func getSnapshot(in context: Context, completion: @escaping (QuickLogEntry) -> Void) {
        completion(QuickLogEntry(date: Date(), waterMl: currentTodayWaterMl(), setsDone: 0))
    }
    
    public func getTimeline(in context: Context, completion: @escaping (Timeline<QuickLogEntry>) -> Void) {
        let now = Date()
        let entry = QuickLogEntry(date: now, waterMl: currentTodayWaterMl(), setsDone: 0)
        let tomorrow = Calendar.autoupdatingCurrent.date(byAdding: .day, value: 1, to: Calendar.autoupdatingCurrent.startOfDay(for: now)) ?? now.addingTimeInterval(3600)
        let timeline = Timeline(entries: [entry], policy: .after(tomorrow))
        completion(timeline)
    }
}

public struct QuickLogEntry: TimelineEntry {
    public let date: Date
    public let waterMl: Int
    public let setsDone: Int
}

public struct QuickLogWidget: Widget {
    public let kind: String = "QuickLogWidget"
    
    public init() {}
    
    public var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: QuickLogProvider()) { entry in
            QuickLogWidgetView(entry: entry)
                .containerBackground(Color(white: 0.08), for: .widget)
        }
        .configurationDisplayName("Titan Quick Log")
        .description("Quick 1-tap logging for water and workout sets.")
        .supportedFamilies([.systemSmall, .accessoryRectangular, .accessoryCircular])
    }
}

public struct QuickLogWidgetView: View {
    public var entry: QuickLogEntry
    @Environment(\.widgetFamily) var family
    
    public var body: some View {
        switch family {
        case .accessoryCircular:
            ZStack {
                Circle().stroke(Color.cyan.opacity(0.3), lineWidth: 3)
                Image(systemName: "drop.fill")
                    .foregroundStyle(.cyan)
            }
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Label("Titan Quick Log", systemImage: "bolt.fill")
                    .font(.caption2.bold())
                Text("\(entry.waterMl) ml • \(entry.setsDone) sets")
                    .font(.headline)
            }
        default:
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Label("Quick Log", systemImage: "sparkles")
                        .font(.caption2.bold())
                        .foregroundStyle(Color(red: 0.56, green: 0.28, blue: 1.0))
                    Spacer()
                }
                
                HStack(spacing: 8) {
                    Button(intent: LogWaterIntent(amountMl: 250)) {
                        VStack(spacing: 2) {
                            Image(systemName: "drop.fill")
                                .font(.subheadline)
                                .foregroundStyle(.cyan)
                            Text("+250ml")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                    
                    Button(intent: CompleteSetIntent()) {
                        VStack(spacing: 2) {
                            Image(systemName: "dumbbell.fill")
                                .font(.subheadline)
                                .foregroundStyle(Color(red: 1.0, green: 0.08, blue: 0.58))
                            Text("+1 Set")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(10)
        }
    }
}

