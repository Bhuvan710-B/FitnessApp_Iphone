import SwiftUI

public struct EmberWeeklyFeelingCard: View {
    @AppStorage("emberPersonalityTone") private var storedToneString: String = "Encouraging"
    @AppStorage("companionName") private var companionName: String = "Ember"
    
    public init() {}
    
    private var tone: PersonalityTone {
        PersonalityTone(rawValue: storedToneString) ?? .encouraging
    }
    
    private struct DayMood: Identifiable {
        let id = UUID()
        let dayName: String
        let mood: EmberMood
        let isToday: Bool
    }
    
    private var weeklyMoods: [DayMood] {
        let days = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        let currentDayIdx = (Calendar.current.component(.weekday, from: Date()) + 5) % 7 // 0 = Mon, 6 = Sun
        
        let sampleMoods: [EmberMood] = [
            .hydrated,
            .hyped,
            .energized,
            .hydrated,
            .hyped,
            .energized,
            .hydrated
        ]
        
        return days.enumerated().map { (idx, name) in
            DayMood(
                dayName: name,
                mood: sampleMoods[idx % sampleMoods.count],
                isToday: idx == currentDayIdx
            )
        }
    }
    
    private var weeklyQuote: String {
        switch tone {
        case .fiery:
            return "WHAT A WEEK! We crushed the iron and kept the flame roaring! Let's carry this heat forward!"
        case .stoic:
            return "Discipline was maintained across 6 of 7 days. Consistency builds an unbreakable foundation."
        case .playful:
            return "I felt so bubbly and energized this week! Thanks for taking good care of me with water and protein!"
        case .encouraging:
            return "You gave me incredible energy all week! Even on quiet days, our flame stayed steady and bright."
        }
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Header
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "flame.fill")
                        .font(.system(size: 13, weight: .black))
                        .foregroundStyle(Color.orange)
                    Text("HOW \(companionName.uppercased()) FELT THIS WEEK")
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .tracking(1.2)
                        .foregroundStyle(Color.orange)
                }
                
                Spacer()
                
                HStack(spacing: 4) {
                    Circle()
                        .fill(Color(red: 0.13, green: 0.77, blue: 0.37))
                        .frame(width: 6, height: 6)
                    Text("94% Stability")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.8))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.white.opacity(0.06), in: Capsule())
            }
            
            // 7-Day Mood Pills
            HStack(spacing: 6) {
                ForEach(weeklyMoods) { item in
                    VStack(spacing: 5) {
                        Text(item.dayName)
                            .font(.system(size: 10, weight: item.isToday ? .black : .medium, design: .rounded))
                            .foregroundStyle(item.isToday ? .white : Color.white.opacity(0.5))
                        
                        ZStack {
                            Circle()
                                .fill(item.mood.coreColor.opacity(0.2))
                                .frame(width: 34, height: 34)
                                .overlay(
                                    Circle()
                                        .stroke(item.isToday ? item.mood.coreColor : Color.white.opacity(0.12), lineWidth: item.isToday ? 2 : 1)
                                )
                            
                            Image(systemName: item.mood.icon)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(item.mood.coreColor)
                        }
                        
                        Text(item.mood.rawValue)
                            .font(.system(size: 8, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.6))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .frame(maxWidth: .infinity)
                }
            }
            .padding(.vertical, 4)
            
            // Quote from Ember
            HStack(alignment: .top, spacing: 10) {
                Text("“")
                    .font(.system(size: 24, weight: .black, design: .rounded))
                    .foregroundStyle(Color.orange)
                    .offset(y: -4)
                
                Text(weeklyQuote)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.85))
                    .lineSpacing(2)
            }
            .padding(10)
            .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
        }
        .padding(16)
        .background(
            LinearGradient(
                colors: [Color(red: 0.12, green: 0.08, blue: 0.05), Color(red: 0.06, green: 0.06, blue: 0.08)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 18)
        )
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(Color.orange.opacity(0.25), lineWidth: 1))
    }
}
