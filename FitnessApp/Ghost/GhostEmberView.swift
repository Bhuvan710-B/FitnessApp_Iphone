import SwiftUI

// MARK: - Ghost Ember View (Translucent Blue-White Past Self Spirit)
public struct GhostEmberView: View {
    public var size: CGFloat = 32
    public var isAhead: Bool = false
    public var isPulseGlowing: Bool = true
    
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hoverOffset: CGFloat = 0.0
    @State private var auraPulse: CGFloat = 1.0
    
    public init(size: CGFloat = 32, isAhead: Bool = false, isPulseGlowing: Bool = true) {
        self.size = size
        self.isAhead = isAhead
        self.isPulseGlowing = isPulseGlowing
    }
    
    public var body: some View {
        ZStack {
            // Ethereal Trailing Glow
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color(red: 0.65, green: 0.88, blue: 1.0).opacity(0.4),
                            Color(red: 0.2, green: 0.5, blue: 0.95).opacity(0.18),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 2,
                        endRadius: size * 0.9
                    )
                )
                .frame(width: size * 1.5, height: size * 1.5)
                .scaleEffect(reduceMotion ? 1.0 : auraPulse)
                .blur(radius: 4)
            
            // Soft Ghost Flame Body
            Image(systemName: "flame.fill")
                .font(.system(size: size * 0.82, weight: .bold))
                .foregroundStyle(
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0.95),
                            Color(red: 0.72, green: 0.92, blue: 1.0).opacity(0.85),
                            Color(red: 0.35, green: 0.65, blue: 0.98).opacity(0.65)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: Color.cyan.opacity(0.6), radius: 6)
            
            // Ghostly Eyes (Translucent white dots)
            HStack(spacing: size * 0.12) {
                Circle()
                    .fill(Color(red: 0.1, green: 0.25, blue: 0.55).opacity(0.85))
                    .frame(width: size * 0.1, height: size * 0.13)
                Circle()
                    .fill(Color(red: 0.1, green: 0.25, blue: 0.55).opacity(0.85))
                    .frame(width: size * 0.1, height: size * 0.13)
            }
            .offset(y: size * 0.08)
        }
        .frame(width: size, height: size)
        .offset(y: reduceMotion ? 0.0 : hoverOffset)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                hoverOffset = -3.0
                auraPulse = 1.15
            }
        }
    }
}

// MARK: - Live Workout Flame Avatar (Fiery Ember)
public struct WorkoutEmberAvatarView: View {
    public var size: CGFloat = 32
    public var isAhead: Bool = false
    
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hoverOffset: CGFloat = 0.0
    
    public init(size: CGFloat = 32, isAhead: Bool = false) {
        self.size = size
        self.isAhead = isAhead
    }
    
    public var body: some View {
        ZStack {
            // Warm Fiery Aura
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.orange.opacity(0.4),
                            Color.red.opacity(0.18),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 2,
                        endRadius: size * 0.9
                    )
                )
                .frame(width: size * 1.5, height: size * 1.5)
                .blur(radius: 4)
            
            // Outer Flame
            Image(systemName: "flame.fill")
                .font(.system(size: size * 0.82, weight: .bold))
                .foregroundStyle(
                    LinearGradient(
                        colors: [
                            Color(red: 1.0, green: 0.95, blue: 0.6),
                            Color(red: 1.0, green: 0.45, blue: 0.1),
                            Color(red: 0.88, green: 0.12, blue: 0.35)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: Color.orange.opacity(0.7), radius: 6)
            
            // Cute Eyes
            HStack(spacing: size * 0.12) {
                Circle()
                    .fill(Color.white)
                    .frame(width: size * 0.11, height: size * 0.14)
                Circle()
                    .fill(Color.white)
                    .frame(width: size * 0.11, height: size * 0.14)
            }
            .offset(y: size * 0.08)
        }
        .frame(width: size, height: size)
        .offset(y: reduceMotion ? 0.0 : hoverOffset)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                hoverOffset = -3.0
            }
        }
    }
}
