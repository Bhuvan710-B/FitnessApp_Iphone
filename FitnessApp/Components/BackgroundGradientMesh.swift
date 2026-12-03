import SwiftUI

public struct BackgroundGradientMesh: View {
    public var activeSection: SectionTheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    // Smooth, continuous blob animation using perlin-like phase offset per blob
    @State private var phaseOffsets: [CGFloat] = [0, 0, 0]

    public init(activeSection: SectionTheme) {
        self.activeSection = activeSection
        // Initialize phases on first appearance
    }

    public var body: some View {
        ZStack {
            // Deep obsidian backdrop
            Color(red: 0.05, green: 0.05, blue: 0.08)
                .ignoresSafeArea()

            if reduceMotion {
                // Static subtle ambient glow for reduce-motion
                RadialGradient(
                    colors: [activeSection.accentColor.opacity(0.18), Color.clear],
                    center: .top,
                    startRadius: 40,
                    endRadius: 400
                )
                .ignoresSafeArea()
            } else {
                // Multi-point glowing mesh with smooth continuous animation
                GeometryReader { geo in
                    let w = geo.size.width
                    let h = geo.size.height

                    // Top-left primary ambient blob
                    Circle()
                        .fill(activeSection.accentColor.opacity(0.22))
                        .frame(width: w * 0.85, height: w * 0.85)
                        .blur(radius: 70)
                        .offset(
                            x: -w * 0.05 - sin(phaseOffsets[0] * 2.0) * w * 0.10,
                            y: -h * 0.02 - cos(phaseOffsets[0] * 1.7) * h * 0.08
                        )

                    // Bottom-right secondary blob
                    Circle()
                        .fill(activeSection.secondaryColor.opacity(0.18))
                        .frame(width: w * 0.75, height: w * 0.75)
                        .blur(radius: 80)
                        .offset(
                            x: w * 0.25 + sin(phaseOffsets[1] * 2.3 + 1.0) * w * 0.30,
                            y: h * 0.55 + cos(phaseOffsets[1] * 1.9 + 0.5) * h * 0.40
                        )

                    // Center subtle highlight
                    Circle()
                        .fill(activeSection.accentColor.opacity(0.08))
                        .frame(width: w * 0.6, height: w * 0.6)
                        .blur(radius: 90)
                        .position(x: w * 0.5, y: h * 0.35)
                }
                .ignoresSafeArea()
                .onAppear {
                    // Start all blobs at slightly different times for organic feel
                    withAnimation(.linear(duration: 15.0).repeatForever(autoreverses: false)) {
                        phaseOffsets = [CGFloat.pi * 0.2, CGFloat.pi * 0.45, CGFloat.pi * 0.73]
                    }
                }
            }
        }
        .animation(.spring(response: 0.6, dampingFraction: 0.8), value: activeSection)
    }
}

