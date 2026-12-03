import SwiftUI

public struct LiquidWaveShape: Shape {
    public var progress: Double
    public var waveHeight: Double
    public var phase: Double
    public var frequency: Double
    
    public var animatableData: AnimatablePair<Double, Double> {
        get { AnimatablePair(progress, phase) }
        set {
            progress = newValue.first
            phase = newValue.second
        }
    }
    
    public func path(in rect: CGRect) -> Path {
        var path = Path()
        
        let width = Double(rect.width)
        let height = Double(rect.height)
        
        // Progress defines baseline water level (0 = bottom, 1 = top)
        let clampedProgress = min(1.0, max(0.0, progress))
        let waterHeight = height * clampedProgress
        let baseLevel = height - waterHeight
        
        path.move(to: CGPoint(x: 0, y: height))
        path.addLine(to: CGPoint(x: 0, y: baseLevel))
        
        let step = 3.0
        for x in stride(from: 0.0, through: width, by: step) {
            let relativeX = x / width
            // Multi-frequency wave math for organic fluid/lava motion
            let sine1 = sin(relativeX * 2 * .pi * frequency + phase)
            let sine2 = sin(relativeX * 4 * .pi * frequency + (phase * 1.5)) * 0.35
            let combinedSine = (sine1 + sine2) * waveHeight
            
            let y = baseLevel + combinedSine
            path.addLine(to: CGPoint(x: x, y: y))
        }
        
        path.addLine(to: CGPoint(x: width, y: height))
        path.closeSubpath()
        
        return path
    }
}

public struct LiquidWaveCanvas: View {
    public var progress: Double
    public var isLavaTheme: Bool
    public var waveHeight: Double
    
    @State private var phase1: Double = 0.0
    @State private var phase2: Double = Double.pi
    
    public init(progress: Double, isLavaTheme: Bool = true, waveHeight: Double = 12.0) {
        self.progress = progress
        self.isLavaTheme = isLavaTheme
        self.waveHeight = waveHeight
    }
    
    public var body: some View {
        TimelineView(.animation) { timeline in
            let date = timeline.date.timeIntervalSinceReferenceDate
            let currentPhase1 = date * 2.5
            let currentPhase2 = date * 1.8 + Double.pi
            
            ZStack {
                // Secondary subtle background wave
                LiquidWaveShape(
                    progress: progress,
                    waveHeight: waveHeight * 0.75,
                    phase: currentPhase2,
                    frequency: 1.2
                )
                .fill(
                    LinearGradient(
                        colors: isLavaTheme
                            ? [Color.purple.opacity(0.4), Color.pink.opacity(0.5)]
                            : [Color.blue.opacity(0.3), Color.cyan.opacity(0.4)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                
                // Primary foreground wave
                LiquidWaveShape(
                    progress: progress,
                    waveHeight: waveHeight,
                    phase: currentPhase1,
                    frequency: 1.0
                )
                .fill(
                    LinearGradient(
                        colors: isLavaTheme
                            ? [
                                Color(red: 1.0, green: 0.3, blue: 0.1),
                                Color(red: 0.9, green: 0.1, blue: 0.4),
                                Color(red: 0.5, green: 0.0, blue: 0.5)
                              ]
                            : [
                                Color(red: 0.0, green: 0.8, blue: 1.0),
                                Color(red: 0.0, green: 0.5, blue: 0.9),
                                Color(red: 0.1, green: 0.2, blue: 0.7)
                              ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                
                // Floating Lava Bubbles / Droplets when in lava theme
                if isLavaTheme && progress > 0.1 {
                    GeometryReader { geo in
                        let w = geo.size.width
                        let h = geo.size.height
                        let waterTop = h * (1.0 - min(1.0, max(0.0, progress)))
                        
                        ForEach(0..<6, id: \.self) { i in
                            let seed = Double(i) * 1.3
                            let bubbleX = (sin(date * 0.8 + seed) * 0.4 + 0.5) * w
                            let cycle = fmod(date * (0.8 + Double(i) * 0.2) + seed * 2.0, 1.0)
                            let bubbleY = h - (cycle * (h - waterTop))
                            let size = 10.0 + Double(i % 3) * 6.0
                            
                            Circle()
                                .fill(
                                    RadialGradient(
                                        colors: [Color.yellow.opacity(0.9), Color.orange.opacity(0.7), Color.clear],
                                        center: .center,
                                        startRadius: 1,
                                        endRadius: size / 2
                                    )
                                )
                                .frame(width: size, height: size)
                                .position(x: bubbleX, y: max(waterTop + 5, bubbleY))
                                .blur(radius: 1.5)
                        }
                    }
                }
            }
        }
    }
}

