import SwiftUI

public struct LavaEffectView: View {
    public var currentMl: Int
    public var targetMl: Int
    public var isLavaTheme: Bool
    
    public var progress: Double {
        guard targetMl > 0 else { return 0 }
        return min(1.0, max(0.0, Double(currentMl) / Double(targetMl)))
    }
    
    public init(currentMl: Int, targetMl: Int, isLavaTheme: Bool = true) {
        self.currentMl = currentMl
        self.targetMl = targetMl
        self.isLavaTheme = isLavaTheme
    }
    
    public var body: some View {
        ZStack {
            // Container backdrop
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(white: 0.12), Color(white: 0.05)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: isLavaTheme ? Color.red.opacity(0.3) : Color.cyan.opacity(0.3), radius: 20, x: 0, y: 10)
            
            // Masked Liquid Wave
            LiquidWaveCanvas(progress: progress, isLavaTheme: isLavaTheme, waveHeight: 14)
                .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
            
            // Specular Glass Highlight
            RoundedRectangle(cornerRadius: 32, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.4),
                            Color.white.opacity(0.05),
                            isLavaTheme ? Color.orange.opacity(0.3) : Color.cyan.opacity(0.3)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    ),
                    lineWidth: 2
                )
            
            // Content overlay
            VStack(spacing: 8) {
                HStack {
                    Image(systemName: isLavaTheme ? "flame.fill" : "drop.fill")
                        .foregroundStyle(isLavaTheme ? Color.yellow : Color.cyan)
                    Text(isLavaTheme ? "LAVA HYDRATION" : "PURE WATER")
                        .font(.caption.bold())
                        .tracking(1.5)
                        .foregroundStyle(.white.opacity(0.8))
                    Spacer()
                    Text("\(Int(progress * 100))%")
                        .font(.headline.monospacedDigit().bold())
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 24)
                .padding(.top, 24)
                
                Spacer()
                
                // Big Digital Amount
                VStack(spacing: 2) {
                    Text("\(currentMl)")
                        .font(.system(size: 48, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.5), radius: 6, x: 0, y: 2)
                    Text("of \(targetMl) ml target")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.75))
                }
                
                Spacer()
                
                // Status pill
                HStack(spacing: 6) {
                    Circle()
                        .fill(progress >= 1.0 ? Color.green : Color.orange)
                        .frame(width: 8, height: 8)
                    Text(progress >= 1.0 ? "Daily Goal Achieved! 🎉" : "Keep drinking to stay primed")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.white.opacity(0.9))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(.ultraThinMaterial, in: Capsule())
                .padding(.bottom, 20)
            }
        }
        .frame(height: 280)
        .padding(.horizontal, 20)
    }
}

