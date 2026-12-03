import SwiftUI
import WidgetKit

public struct LavaWaveIslandShape: Shape {
    public var progress: Double
    public var phase: Double
    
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
        
        let clamped = min(1.0, max(0.0, progress))
        let waterHeight = height * clamped
        let baseLevel = height - waterHeight
        
        path.move(to: CGPoint(x: 0, y: height))
        path.addLine(to: CGPoint(x: 0, y: baseLevel))
        
        let step = 4.0
        for x in stride(from: 0.0, through: width, by: step) {
            let relativeX = x / width
            let sine = sin(relativeX * 2 * .pi * 1.5 + phase) * 4.0
            let y = baseLevel + sine
            path.addLine(to: CGPoint(x: x, y: y))
        }
        
        path.addLine(to: CGPoint(x: width, y: height))
        path.closeSubpath()
        return path
    }
}

public struct LavaWaveIslandView: View {
    public var progress: Double
    public var phase: Double
    public var isLavaTheme: Bool
    
    public init(progress: Double, phase: Double, isLavaTheme: Bool = true) {
        self.progress = progress
        self.phase = phase
        self.isLavaTheme = isLavaTheme
    }
    
    public var body: some View {
        ZStack {
            // Container background
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(white: 0.12))
            
            // Lava / Wave Shape
            LavaWaveIslandShape(progress: progress, phase: phase)
                .fill(
                    LinearGradient(
                        colors: isLavaTheme
                            ? [Color(red: 1.0, green: 0.35, blue: 0.0), Color(red: 0.9, green: 0.1, blue: 0.3)]
                            : [Color.cyan, Color.blue],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: 12))
            
            // Subtle specular glass outline
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.white.opacity(0.15), lineWidth: 1)
        }
    }
}

