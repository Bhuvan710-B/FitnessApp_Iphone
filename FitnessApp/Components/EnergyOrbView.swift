import SwiftUI

public struct EnergyOrbView: View {
    public var calorieCurrent: Int
    public var calorieTarget: Int
    public var setsCurrent: Int
    public var setsTarget: Int
    public var waterCurrentMl: Int
    public var waterTargetMl: Int
    
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isPulsing: Bool = false
    
    public init(
        calorieCurrent: Int,
        calorieTarget: Int,
        setsCurrent: Int,
        setsTarget: Int,
        waterCurrentMl: Int,
        waterTargetMl: Int
    ) {
        self.calorieCurrent = calorieCurrent
        self.calorieTarget = max(1, calorieTarget)
        self.setsCurrent = setsCurrent
        self.setsTarget = max(1, setsTarget)
        self.waterCurrentMl = waterCurrentMl
        self.waterTargetMl = max(1, waterTargetMl)
    }
    
    public var calorieProgress: Double {
        min(1.0, Double(calorieCurrent) / Double(calorieTarget))
    }
    
    public var setsProgress: Double {
        min(1.0, Double(setsCurrent) / Double(setsTarget))
    }
    
    public var waterProgress: Double {
        min(1.0, Double(waterCurrentMl) / Double(waterTargetMl))
    }
    
    public var overallEnergyProgress: Double {
        min(1.0, max(0.04, (calorieProgress * 0.4) + (setsProgress * 0.35) + (waterProgress * 0.25)))
    }
    
    public var body: some View {
        VStack(spacing: Spacing.md) {
            ZStack {
                // Outer Ambient Energy Halo
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                SectionTheme.today.accentColor.opacity(0.35),
                                SectionTheme.workouts.accentColor.opacity(0.18),
                                Color.clear
                            ],
                            center: .center,
                            startRadius: 40,
                            endRadius: 130
                        )
                    )
                    .frame(width: 260, height: 260)
                    .scaleEffect(isPulsing ? 1.05 : 0.96)
                    .animation(reduceMotion ? .none : .easeInOut(duration: 2.8).repeatForever(autoreverses: true), value: isPulsing)
                
                // The Liquid Core Orb
                ZStack {
                    // Dark Inner Glass Depth
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [Color(white: 0.12), Color(white: 0.04)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .frame(width: 190, height: 190)
                    
                    // Liquid Wave (TimelineView Canvas)
                    if reduceMotion {
                        Circle()
                            .fill(
                                LinearGradient(
                                    colors: [
                                        SectionTheme.today.accentColor,
                                        SectionTheme.workouts.accentColor
                                    ],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(width: 190, height: 190)
                            .mask(
                                GeometryReader { geo in
                                    Rectangle()
                                        .frame(height: geo.size.height * overallEnergyProgress)
                                        .offset(y: geo.size.height * (1.0 - overallEnergyProgress))
                                }
                            )
                    } else {
                        LiquidOrbCanvas(progress: overallEnergyProgress)
                            .frame(width: 190, height: 190)
                            .clipShape(Circle())
                    }
                    
                    // Glass Rim & Specular Flare
                    Circle()
                        .strokeBorder(
                            LinearGradient(
                                colors: [
                                    Color.white.opacity(0.65),
                                    Color.white.opacity(0.15),
                                    SectionTheme.today.accentColor.opacity(0.4),
                                    Color.clear
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 2.5
                        )
                        .frame(width: 190, height: 190)
                    
                    // Center Energy Metric Badge
                    VStack(spacing: 0) {
                        Text("\(Int(overallEnergyProgress * 100))%")
                            .font(.heroNumber(42))
                            .foregroundStyle(.white)
                            .contentTransition(.numericText())
                            .shadow(color: Color.black.opacity(0.6), radius: 6, x: 0, y: 3)
                        
                        Text("ENERGY")
                            .font(.system(size: 10, weight: .black, design: .rounded))
                            .tracking(2.5)
                            .foregroundStyle(Color.white.opacity(0.8))
                    }
                }
            }
            .onAppear {
                isPulsing = true
            }
            
            // Orbiting Stat Pills (Replacing Apple concentric rings)
            HStack(spacing: Spacing.sm) {
                statPill(
                    icon: "flame.fill",
                    label: "Calories",
                    value: "\(calorieCurrent)",
                    target: "\(calorieTarget) kcal",
                    progress: calorieProgress,
                    color: Color(red: 1.0, green: 0.35, blue: 0.15)
                )
                
                statPill(
                    icon: "dumbbell.fill",
                    label: "Sets",
                    value: "\(setsCurrent)",
                    target: "\(setsTarget) sets",
                    progress: setsProgress,
                    color: SectionTheme.workouts.accentColor
                )
                
                statPill(
                    icon: "drop.fill",
                    label: "Water",
                    value: "\(waterCurrentMl)",
                    target: "\(waterTargetMl) ml",
                    progress: waterProgress,
                    color: SectionTheme.hydration.accentColor
                )
            }
            .padding(.horizontal, Spacing.xs)
        }
        .animation(.spring(response: 0.55, dampingFraction: 0.8), value: waterCurrentMl)
        .animation(.spring(response: 0.55, dampingFraction: 0.8), value: calorieCurrent)
        .animation(.spring(response: 0.55, dampingFraction: 0.8), value: setsCurrent)
    }
    
    private func statPill(
        icon: String,
        label: String,
        value: String,
        target: String,
        progress: Double,
        color: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 5) {
                ZStack {
                    Circle()
                        .fill(color.opacity(0.18))
                        .frame(width: 18, height: 18)
                    Image(systemName: icon)
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(color)
                }
                Text(label.uppercased())
                    .font(.system(size: 9, weight: .black, design: .rounded))
                    .tracking(0.8)
                    .foregroundStyle(Color.white.opacity(0.7))
            }
            
            Text(value)
                .font(.system(size: 19, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .contentTransition(.numericText())
            
            Text(target)
                .font(.system(size: 9, weight: .semibold, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.45))
            
            // Glowing Progress Bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.08))
                        .frame(height: 4)
                    
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [color.opacity(0.7), color],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: progress > 0 ? max(4, geo.size.width * CGFloat(progress)) : 0, height: 4)
                        .shadow(color: color.opacity(0.6), radius: 3, y: 1)
                }
            }
            .frame(height: 4)
            .padding(.top, 2)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(white: 0.08).opacity(0.9))
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(
                            LinearGradient(
                                colors: [
                                    color.opacity(0.4),
                                    Color.white.opacity(0.06),
                                    Color.clear
                                ],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 1
                        )
                )
                .shadow(color: color.opacity(0.12), radius: 8, y: 4)
        )
    }
}

// MARK: - Sinusoidal Liquid Orb Canvas
public struct LiquidOrbCanvas: View {
    public var progress: Double
    
    public var body: some View {
        TimelineView(.animation) { timeline in
            let time = timeline.date.timeIntervalSinceReferenceDate
            let phase1 = time * 2.8
            let phase2 = time * 1.7 + Double.pi
            
            Canvas { context, size in
                let w = size.width
                let h = size.height
                let baseWaterHeight = h * CGFloat(min(1.0, max(0.02, progress)))
                let baseY = h - baseWaterHeight
                
                // Secondary Wave (Purple/Magenta)
                var path2 = Path()
                path2.move(to: CGPoint(x: 0, y: h))
                path2.addLine(to: CGPoint(x: 0, y: baseY))
                for x in stride(from: 0.0, through: w, by: 4.0) {
                    let relX = x / w
                    let s = sin(relX * .pi * 2.5 + phase2) * 8.0
                    path2.addLine(to: CGPoint(x: x, y: baseY + s))
                }
                path2.addLine(to: CGPoint(x: w, y: h))
                path2.closeSubpath()
                
                let grad2 = Gradient(colors: [
                    SectionTheme.today.secondaryColor.opacity(0.4),
                    SectionTheme.workouts.accentColor.opacity(0.6)
                ])
                context.fill(path2, with: .linearGradient(grad2, startPoint: CGPoint(x: 0, y: baseY), endPoint: CGPoint(x: 0, y: h)))
                
                // Primary Wave (Electric Violet to Hot Magenta)
                var path1 = Path()
                path1.move(to: CGPoint(x: 0, y: h))
                path1.addLine(to: CGPoint(x: 0, y: baseY))
                for x in stride(from: 0.0, through: w, by: 3.0) {
                    let relX = x / w
                    let s1 = sin(relX * .pi * 2.2 + phase1) * 9.0
                    let s2 = sin(relX * .pi * 4.4 + phase1 * 1.6) * 3.5
                    path1.addLine(to: CGPoint(x: x, y: baseY + s1 + s2))
                }
                path1.addLine(to: CGPoint(x: w, y: h))
                path1.closeSubpath()
                
                let grad1 = Gradient(colors: [
                    SectionTheme.today.accentColor,
                    SectionTheme.workouts.accentColor,
                    SectionTheme.today.secondaryColor
                ])
                context.fill(path1, with: .linearGradient(grad1, startPoint: CGPoint(x: 0, y: baseY), endPoint: CGPoint(x: 0, y: h)))
            }
        }
    }
}

