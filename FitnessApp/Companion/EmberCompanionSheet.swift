import SwiftUI

public struct EmberCompanionSheet: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("companionName") private var companionName: String = "Ember"
    
    public let stage: EmberStage
    public let mood: EmberMood
    public let streakDays: Int
    
    @State private var isEditingName: Bool = false
    @State private var editedName: String = ""
    @State private var touchCount: Int = 0
    
    public init(stage: EmberStage, mood: EmberMood, streakDays: Int) {
        self.stage = stage
        self.mood = mood
        self.streakDays = streakDays
    }
    
    // Days needed for next evolution
    private var nextStageRequirement: (nextStage: EmberStage?, currentDayInStage: Int, totalDaysInStage: Int, daysRemaining: Int) {
        switch stage {
        case .spark:
            let cur = min(3, max(1, streakDays))
            return (.ember, cur, 3, max(1, 4 - streakDays))
        case .ember:
            let cur = min(7, max(1, streakDays - 3))
            return (.flame, cur, 7, max(1, 11 - streakDays))
        case .flame:
            let cur = min(15, max(1, streakDays - 10))
            return (.blaze, cur, 15, max(1, 26 - streakDays))
        case .blaze:
            let cur = min(20, max(1, streakDays - 25))
            return (.inferno, cur, 20, max(1, 46 - streakDays))
        case .inferno:
            let cur = min(25, max(1, streakDays - 45))
            return (.starfire, cur, 25, max(1, 71 - streakDays))
        case .starfire:
            return (nil, streakDays, 100, 0)
        }
    }
    
    public var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: Spacing.xl) {
                    // Header Name & Rename
                    VStack(spacing: 4) {
                        HStack(spacing: 6) {
                            Text(companionName)
                                .font(.system(size: 24, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                            
                            Button {
                                editedName = companionName
                                isEditingName = true
                            } label: {
                                Image(systemName: "pencil.circle.fill")
                                    .font(.system(size: 16))
                                    .foregroundStyle(Color.white.opacity(0.4))
                            }
                        }
                        
                        Text("Your Living Flame Spirit")
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.6))
                    }
                    .padding(.top, Spacing.xs)
                    
                    // Living Ember in center for user's level
                    ZStack {
                        // Ambient radial glow matching mood
                        Circle()
                            .fill(mood.coreColor.opacity(0.2))
                            .frame(width: 220, height: 220)
                            .blur(radius: 40)
                        
                        EmberView(
                            stage: stage,
                            mood: mood,
                            event: .idle,
                            size: 200
                        ) {
                            touchCount += 1
                        }
                    }
                    .frame(height: 240)
                    
                    // Mood & Level Status Pills
                    HStack(spacing: 10) {
                        HStack(spacing: 6) {
                            Image(systemName: mood.icon)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(mood.coreColor)
                            Text(mood.rawValue)
                                .font(.system(size: 13, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(mood.midColor.opacity(0.25), in: Capsule())
                        .overlay(Capsule().stroke(mood.midColor.opacity(0.5), lineWidth: 1))
                        
                        HStack(spacing: 6) {
                            Image(systemName: "flame.fill")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.orange)
                            Text("Stage \(stage.rawValue) • \(stage.title)")
                                .font(.system(size: 13, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Color.white.opacity(0.08), in: Capsule())
                    }
                    
                    // Stage Description & Mood Narrative
                    VStack(spacing: 8) {
                        Text(stage.description)
                            .font(.system(size: 13, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.8))
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, Spacing.md)
                        
                        Text(moodNarrative)
                            .font(.system(size: 11, weight: .medium, design: .rounded))
                            .foregroundStyle(mood.coreColor)
                            .padding(.horizontal, Spacing.md)
                    }
                    
                    // Evolution Progress Card
                    evolutionCard
                    
                    // Weekly Feeling Card (Part 3)
                    EmberWeeklyFeelingCard()
                    
                    // Evolution Roadmap
                    journeyRoadmap
                    
                    // Interactive Gesture Tip
                    HStack(spacing: 8) {
                        Image(systemName: "hand.tap.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(.orange)
                        Text("Tap Ember to squish and cast sparks • Hold to brighten flame")
                            .font(.system(size: 11, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.5))
                    }
                    .padding(.top, Spacing.xs)
                }
                .padding(.horizontal, Spacing.md)
                .padding(.bottom, Spacing.xxl)
            }
            .scrollIndicators(.hidden)
            .navigationTitle("Companion")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                }
            }
            .alert("Rename Companion", isPresented: $isEditingName) {
                TextField("Ember", text: $editedName)
                Button("Save") {
                    if !editedName.trimmingCharacters(in: .whitespaces).isEmpty {
                        companionName = editedName.trimmingCharacters(in: .whitespaces)
                    }
                }
                Button("Cancel", role: .cancel) {}
            }
        }
    }
    
    // MARK: - Mood Narrative
    private var moodNarrative: String {
        switch mood {
        case .energized:
            return "⚡️ High energy fueled by today's training sessions."
        case .hydrated:
            return "💧 Calm cyan core. Cellular hydration is fully saturated."
        case .thirsty:
            return "☀️ Flame is dimming. Drink a glass of water to brighten Ember."
        case .hungry:
            return "🔥 Restless flicker. Add food to restore equilibrium."
        case .sleepy:
            return "🌙 Resting peacefully. Muscles and spirit are recovering for tomorrow."
        case .hyped:
            return "✨ White-hot intensity! Personal records broken."
        }
    }
    
    // MARK: - Evolution Progress Card
    private var evolutionCard: some View {
        let req = nextStageRequirement
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("EVOLUTION PROGRESS")
                    .font(.system(size: 10, weight: .black, design: .rounded))
                    .tracking(1.4)
                    .foregroundStyle(.orange)
                
                Spacer()
                
                if let next = req.nextStage {
                    Text("\(req.daysRemaining) days to \(next.title)")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.8))
                } else {
                    Text("Max Form Achieved")
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(.yellow)
                }
            }
            
            // Progress Bar
            let fraction = Double(req.currentDayInStage) / Double(max(1, req.totalDaysInStage))
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.08))
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [.orange, .yellow],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(8, geo.size.width * CGFloat(fraction)))
                }
            }
            .frame(height: 8)
            
            HStack {
                Text("Current: Day \(streakDays)")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.white.opacity(0.5))
                Spacer()
                Text(stage.dayRange)
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color.white.opacity(0.5))
            }
        }
        .padding(Spacing.md)
        .layeredGlass(accent: .orange, cornerRadius: CornerRadius.md)
    }
    
    // MARK: - Journey Roadmap
    private var journeyRoadmap: some View {
        VStack(alignment: .leading, spacing: Spacing.sm) {
            Text("STAGES OF EVOLUTION")
                .font(.system(size: 10, weight: .black, design: .rounded))
                .tracking(1.4)
                .foregroundStyle(Color.white.opacity(0.6))
            
            HStack(spacing: 8) {
                ForEach(EmberStage.allCases) { itemStage in
                    let isUnlocked = itemStage.rawValue <= stage.rawValue
                    let isCurrent = itemStage == stage
                    
                    VStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .fill(isCurrent ? Color.orange.opacity(0.3) : (isUnlocked ? Color.white.opacity(0.1) : Color.white.opacity(0.03)))
                                .frame(width: 40, height: 40)
                                .overlay(
                                    Circle()
                                        .stroke(isCurrent ? Color.orange : (isUnlocked ? Color.white.opacity(0.2) : Color.clear), lineWidth: isCurrent ? 2 : 1)
                                )
                                .shadow(color: isCurrent ? Color.orange.opacity(0.6) : Color.clear, radius: 8)
                            
                            if isUnlocked {
                                Image(systemName: "flame.fill")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(isCurrent ? Color.orange : Color.white.opacity(0.7))
                            } else {
                                Image(systemName: "lock.fill")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Color.white.opacity(0.25))
                            }
                        }
                        
                        Text(itemStage.title)
                            .font(.system(size: 9, weight: isCurrent ? .black : .medium, design: .rounded))
                            .foregroundStyle(isCurrent ? .white : Color.white.opacity(0.4))
                        
                        Text(itemStage.dayRange)
                            .font(.system(size: 8, design: .monospaced))
                            .foregroundStyle(Color.white.opacity(0.3))
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(Spacing.md)
        .layeredGlass(accent: Color.white.opacity(0.1), cornerRadius: CornerRadius.md)
    }
}

