import SwiftUI
import Charts
import SwiftData

// MARK: - Shrinking Ring-less Rest Progress Bar with Pulsing Glow & Ghost Rest Marker
public struct ShrinkingRestProgressBar: View {
    public var secondsRemaining: Int
    public var totalSeconds: Int
    public var ghostRestSeconds: Int? = nil
    public var onSkip: () -> Void
    
    @State private var pulseGlow: Bool = false
    
    public var progress: Double {
        guard totalSeconds > 0 else { return 0 }
        return min(1.0, max(0.0, Double(secondsRemaining) / Double(totalSeconds)))
    }
    
    public init(
        secondsRemaining: Int,
        totalSeconds: Int,
        ghostRestSeconds: Int? = nil,
        onSkip: @escaping () -> Void
    ) {
        self.secondsRemaining = secondsRemaining
        self.totalSeconds = totalSeconds
        self.ghostRestSeconds = ghostRestSeconds
        self.onSkip = onSkip
    }
    
    public var body: some View {
        VStack(spacing: Spacing.xs) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "timer")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(SectionTheme.workouts.accentColor)
                    Text("REST INTERVAL")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .tracking(1.5)
                        .foregroundStyle(Color.white.opacity(0.8))
                }
                
                Spacer()
                
                if let ghostRest = ghostRestSeconds {
                    HStack(spacing: 3) {
                        Image(systemName: "figure.run")
                            .font(.system(size: 9, weight: .bold))
                        Text("Ghost: \(ghostRest)s")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                    }
                    .foregroundStyle(Color.cyan)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.cyan.opacity(0.15), in: Capsule())
                }
                
                Text("\(secondsRemaining)s")
                    .font(.heroNumber(18))
                    .foregroundStyle(SectionTheme.workouts.accentColor)
                    .contentTransition(.numericText())
                
                Button("Skip") {
                    onSkip()
                }
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .padding(.horizontal, Spacing.sm)
                .padding(.vertical, 4)
                .background(Color.white.opacity(0.1))
                .clipShape(Capsule())
            }
            
            // Linear Shrinking Glow Bar with Ghost Rest Marker (Stage G2)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.1))
                    
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [
                                    SectionTheme.workouts.accentColor,
                                    Color.orange
                                ],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(8, geo.size.width * CGFloat(progress)))
                        .shadow(
                            color: SectionTheme.workouts.accentColor.opacity(pulseGlow ? 0.9 : 0.4),
                            radius: pulseGlow ? 12 : 5,
                            x: 0,
                            y: 0
                        )
                    
                    // Thin Informational Ghost Marker on the progress bar
                    if let ghostRest = ghostRestSeconds, totalSeconds > 0 {
                        let markerRatio = min(1.0, max(0.0, CGFloat(ghostRest) / CGFloat(totalSeconds)))
                        let markerX = geo.size.width * markerRatio
                        
                        ZStack {
                            Rectangle()
                                .fill(Color.cyan)
                                .frame(width: 2, height: 16)
                                .shadow(color: Color.cyan, radius: 4)
                        }
                        .offset(x: min(geo.size.width - 4, max(2, markerX - 1)))
                    }
                }
            }
            .frame(height: 10)
        }
        .padding(Spacing.md)
        .layeredGlass(accent: SectionTheme.workouts.accentColor, cornerRadius: CornerRadius.md)
        .onAppear {
            withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                pulseGlow = true
            }
        }
    }
}

// MARK: - Interactive Consistency Heat Map
public struct WeeklyConsistencyHeatMap: View {
    public var sessions: [WorkoutSession]
    public var onLogForDate: ((Date) -> Void)?
    
    @State private var selectedDate: Date = Calendar.current.startOfDay(for: Date())
    
    private let calendar = Calendar.current
    private let dayHeaders = ["M", "T", "W", "T", "F", "S", "S"]
    
    public init(sessions: [WorkoutSession] = [], onLogForDate: ((Date) -> Void)? = nil) {
        self.sessions = sessions
        self.onLogForDate = onLogForDate
    }
    
    // 28 days (4 weeks) leading up to today
    private var daysGrid: [Date] {
        let today = calendar.startOfDay(for: Date())
        var dates: [Date] = []
        for i in (0..<28).reversed() {
            if let date = calendar.date(byAdding: .day, value: -i, to: today) {
                dates.append(date)
            }
        }
        return dates
    }
    
    private func sessionsForDay(_ date: Date) -> [WorkoutSession] {
        sessions.filter { calendar.isDate($0.date, inSameDayAs: date) }
    }
    
    private func setsForDay(_ date: Date) -> Int {
        sessionsForDay(date).reduce(0) { $0 + $1.totalSetsCompleted }
    }
    
    private func volumeForDay(_ date: Date) -> Double {
        sessionsForDay(date).reduce(0.0) { $0 + $1.totalVolumeKg }
    }
    
    private var streakDaysCount: Int {
        var streak = 0
        let today = calendar.startOfDay(for: Date())
        for i in 0..<30 {
            guard let checkDate = calendar.date(byAdding: .day, value: -i, to: today) else { break }
            let hasWorkout = !sessionsForDay(checkDate).isEmpty
            if hasWorkout {
                streak += 1
            } else if i > 0 {
                break
            }
        }
        return max(1, streak)
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            // Header
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "calendar.badge.clock")
                        .foregroundStyle(SectionTheme.workouts.accentColor)
                    Text("TRAINING HEAT MAP (4 WEEKS)")
                        .font(.system(size: 11, weight: .black, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.8))
                }
                Spacer()
                HStack(spacing: 4) {
                    Image(systemName: "flame.fill")
                        .foregroundStyle(.orange)
                    Text("\(streakDaysCount) Day Streak")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(.orange)
                }
            }
            
            // Grid of 28 days (7 columns x 4 rows)
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 7), spacing: 6) {
                ForEach(daysGrid, id: \.self) { date in
                    let sets = setsForDay(date)
                    let isSelected = calendar.isDate(date, inSameDayAs: selectedDate)
                    let isToday = calendar.isDateInToday(date)
                    
                    Button {
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                            selectedDate = date
                        }
                    } label: {
                        RoundedRectangle(cornerRadius: 6)
                            .fill(heatMapCellColor(sets: sets))
                            .frame(height: 26)
                            .overlay(
                                RoundedRectangle(cornerRadius: 6)
                                    .stroke(
                                        isSelected
                                            ? Color.white
                                            : (isToday ? SectionTheme.workouts.accentColor : Color.clear),
                                        lineWidth: isSelected ? 2 : 1
                                    )
                            )
                            .shadow(
                                color: sets > 0 ? SectionTheme.workouts.accentColor.opacity(0.3) : Color.clear,
                                radius: 4
                            )
                    }
                }
            }
            
            // Day Inspector Drawer (Useful & Sensible inspection)
            dayInspectorDrawer
        }
        .padding(Spacing.md)
        .layeredGlass(accent: SectionTheme.workouts.accentColor, cornerRadius: CornerRadius.md)
    }
    
    private func heatMapCellColor(sets: Int) -> Color {
        if sets == 0 {
            return Color.white.opacity(0.06)
        } else if sets <= 6 {
            return SectionTheme.workouts.accentColor.opacity(0.35)
        } else if sets <= 12 {
            return SectionTheme.workouts.accentColor.opacity(0.7)
        } else {
            return SectionTheme.workouts.accentColor
        }
    }
    
    private var dayInspectorDrawer: some View {
        let daySessions = sessionsForDay(selectedDate)
        let sets = setsForDay(selectedDate)
        let volume = volumeForDay(selectedDate)
        let isToday = calendar.isDateInToday(selectedDate)
        
        return VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(selectedDate.formatted(date: .abbreviated, time: .omitted))
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                
                if isToday {
                    Text("TODAY")
                        .font(.system(size: 9, weight: .black, design: .rounded))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(SectionTheme.workouts.accentColor.opacity(0.3), in: Capsule())
                        .foregroundStyle(SectionTheme.workouts.accentColor)
                }
                
                Spacer()
                
                if !daySessions.isEmpty {
                    Text("\(sets) sets • \(Int(volume)) kg")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(SectionTheme.workouts.accentColor)
                } else {
                    Text("Rest Day")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.5))
                }
            }
            
            if !daySessions.isEmpty {
                VStack(spacing: 4) {
                    ForEach(daySessions) { s in
                        HStack {
                            Text(s.name)
                                .font(.system(size: 12, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white)
                            Spacer()
                            HStack(spacing: 4) {
                                ForEach(s.primaryMusclesWorked.prefix(3)) { muscle in
                                    Text(muscle.rawValue)
                                        .font(.system(size: 9, weight: .bold, design: .rounded))
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(muscle.tintColor.opacity(0.2), in: Capsule())
                                        .foregroundStyle(muscle.tintColor)
                                }
                            }
                        }
                        .padding(8)
                        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 8))
                    }
                }
            } else {
                HStack {
                    Text("No workout recorded on this date.")
                        .font(.system(size: 11, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.5))
                    Spacer()
                    Button {
                        onLogForDate?(selectedDate)
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "plus.circle.fill")
                            Text("Log Past Workout")
                        }
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(SectionTheme.workouts.accentColor)
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .padding(10)
        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
    }
}

// MARK: - Swift Charts Weekly Volume Comparison Card
public struct VolumeDataPoint: Identifiable {
    public let id = UUID()
    public let day: String
    public let volumeKg: Double
    public let week: String // "This Week" vs "Last Week"
}

public struct WeeklyComparisonChartView: View {
    @Query(sort: \WorkoutSession.date, order: .reverse) private var sessions: [WorkoutSession]
    
    public init() {}
    
    private var chartData: (points: [VolumeDataPoint], thisWeekTotal: Double, lastWeekTotal: Double, deltaText: String, isPositive: Bool) {
        let calendar = Calendar.current
        let now = Date()
        
        // Find start of current week (Monday)
        var cal = calendar
        cal.firstWeekday = 2 // Monday
        guard let currentWeekInterval = cal.dateInterval(of: .weekOfYear, for: now) else {
            return ([], 0, 0, "No data", false)
        }
        let currentWeekStart = currentWeekInterval.start
        guard let lastWeekStart = cal.date(byAdding: .weekOfYear, value: -1, to: currentWeekStart) else {
            return ([], 0, 0, "No data", false)
        }
        
        let dayNames = ["Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun"]
        var points: [VolumeDataPoint] = []
        var thisWeekSum: Double = 0
        var lastWeekSum: Double = 0
        
        for i in 0..<7 {
            let dayName = dayNames[i]
            guard let thisWeekDate = cal.date(byAdding: .day, value: i, to: currentWeekStart),
                  let lastWeekDate = cal.date(byAdding: .day, value: i, to: lastWeekStart) else { continue }
            
            // Compute volume for this specific day this week
            let thisDaySessions = sessions.filter { cal.isDate($0.date, inSameDayAs: thisWeekDate) }
            let thisVol = thisDaySessions.reduce(0.0) { sum, s in
                sum + (s.totalVolumeKg > 0 ? s.totalVolumeKg : s.exercises.reduce(0.0) { eSum, ex in
                    eSum + ex.sets.reduce(0.0) { $0 + ($1.weightKg * Double($1.reps)) }
                })
            }
            thisWeekSum += thisVol
            points.append(VolumeDataPoint(day: dayName, volumeKg: thisVol, week: "This Week"))
            
            // Compute volume for this specific day last week
            let lastDaySessions = sessions.filter { cal.isDate($0.date, inSameDayAs: lastWeekDate) }
            let lastVol = lastDaySessions.reduce(0.0) { sum, s in
                sum + (s.totalVolumeKg > 0 ? s.totalVolumeKg : s.exercises.reduce(0.0) { eSum, ex in
                    eSum + ex.sets.reduce(0.0) { $0 + ($1.weightKg * Double($1.reps)) }
                })
            }
            lastWeekSum += lastVol
            points.append(VolumeDataPoint(day: dayName, volumeKg: lastVol, week: "Last Week"))
        }
        
        // Calculate progression delta
        var deltaText = "Baseline week"
        var isPositive = true
        if lastWeekSum > 0 {
            let diff = ((thisWeekSum - lastWeekSum) / lastWeekSum) * 100
            let sign = diff >= 0 ? "+" : ""
            deltaText = "\(sign)\(Int(diff))% vs last week"
            isPositive = diff >= 0
        } else if thisWeekSum > 0 {
            deltaText = "\(Int(thisWeekSum).formatted()) kg logged this week"
            isPositive = true
        } else {
            deltaText = "Log your first workout this week"
            isPositive = true
        }
        
        return (points, thisWeekSum, lastWeekSum, deltaText, isPositive)
    }
    
    public var body: some View {
        let data = chartData
        
        VStack(alignment: .leading, spacing: Spacing.sm) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Weekly Volume Progression")
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                    Text(data.deltaText)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(data.isPositive ? Color.green : Color.orange)
                }
                Spacer()
                HStack(spacing: 8) {
                    chartLegend(label: "This Week", color: SectionTheme.workouts.accentColor)
                    chartLegend(label: "Last Week", color: Color.white.opacity(0.3))
                }
            }
            
            if data.thisWeekTotal == 0 && data.lastWeekTotal == 0 {
                // Informative Empty State placeholder
                VStack(spacing: 8) {
                    Image(systemName: "chart.bar.xaxis")
                        .font(.system(size: 28))
                        .foregroundStyle(Color.white.opacity(0.25))
                    Text("No volume recorded yet for this 14-day cycle.")
                        .font(.system(size: 11, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.5))
                }
                .frame(maxWidth: .infinity)
                .frame(height: 120)
                .background(Color.white.opacity(0.02), in: RoundedRectangle(cornerRadius: 8))
            } else {
                Chart(data.points) { point in
                    BarMark(
                        x: .value("Day", point.day),
                        y: .value("Volume (kg)", point.volumeKg)
                    )
                    .foregroundStyle(by: .value("Week", point.week))
                    .position(by: .value("Week", point.week))
                    .cornerRadius(4)
                }
                .chartForegroundStyleScale([
                    "This Week": SectionTheme.workouts.accentColor,
                    "Last Week": Color.white.opacity(0.25)
                ])
                .chartLegend(.hidden)
                .frame(height: 140)
            }
        }
        .padding(Spacing.md)
        .layeredGlass(accent: SectionTheme.workouts.accentColor, cornerRadius: CornerRadius.md)
    }
    
    private func chartLegend(label: String, color: Color) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(label)
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.6))
        }
    }
}

