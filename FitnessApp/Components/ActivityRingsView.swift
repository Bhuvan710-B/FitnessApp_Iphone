import SwiftUI

public struct ActivityRing: View {
    public var progress: Double
    public var strokeWidth: CGFloat
    public var gradientColors: [Color]
    public var iconName: String?
    
    public init(
        progress: Double,
        strokeWidth: CGFloat = 16,
        gradientColors: [Color],
        iconName: String? = nil
    ) {
        self.progress = progress
        self.strokeWidth = strokeWidth
        self.gradientColors = gradientColors
        self.iconName = iconName
    }
    
    public var body: some View {
        ZStack {
            // Track
            Circle()
                .stroke(gradientColors.first?.opacity(0.18) ?? Color.gray.opacity(0.2), lineWidth: strokeWidth)
            
            // Progress arc
            Circle()
                .trim(from: 0.0, to: CGFloat(min(1.0, max(0.001, progress))))
                .stroke(
                    AngularGradient(
                        gradient: Gradient(colors: gradientColors),
                        center: .center,
                        startAngle: .degrees(-90),
                        endAngle: .degrees(270)
                    ),
                    style: StrokeStyle(lineWidth: strokeWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.spring(response: 0.8, dampingFraction: 0.75), value: progress)
        }
    }
}

public struct ActivityRingsView: View {
    public var caloriesProgress: Double
    public var workoutProgress: Double
    public var waterProgress: Double
    
    public init(caloriesProgress: Double, workoutProgress: Double, waterProgress: Double) {
        self.caloriesProgress = caloriesProgress
        self.workoutProgress = workoutProgress
        self.waterProgress = waterProgress
    }
    
    public var body: some View {
        ZStack {
            // Outer Ring: Calories / Burn
            ActivityRing(
                progress: caloriesProgress,
                strokeWidth: 15,
                gradientColors: [Color.red, Color.orange]
            )
            .frame(width: 150, height: 150)
            
            // Middle Ring: Workout / Sets
            ActivityRing(
                progress: workoutProgress,
                strokeWidth: 15,
                gradientColors: [Color.green, Color.mint]
            )
            .frame(width: 114, height: 114)
            
            // Inner Ring: Hydration
            ActivityRing(
                progress: waterProgress,
                strokeWidth: 15,
                gradientColors: [Color.cyan, Color.blue]
            )
            .frame(width: 78, height: 78)
        }
    }
}

