import SwiftUI

public struct TiltResponsiveWaterView: View {
    public var currentMl: Int
    public var targetMl: Int
    public var onAddWater: (Int) -> Void
    
    @ObservedObject private var motion = MotionManager.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    
    // Animation triggers & Interactive Drag Slosh
    @State private var manualTilt: Double = 0.0
    @State private var dropletOffset: CGFloat = -180
    @State private var dropletOpacity: Double = 0.0
    @State private var rippleScale: CGFloat = 0.2
    @State private var rippleOpacity: Double = 0.0
    
    public var progress: Double {
        guard targetMl > 0, currentMl > 0 else { return 0 }
        return min(1.0, Double(currentMl) / Double(targetMl))
    }
    
    public init(currentMl: Int, targetMl: Int, onAddWater: @escaping (Int) -> Void) {
        self.currentMl = currentMl
        self.targetMl = targetMl
        self.onAddWater = onAddWater
    }
    
    public var body: some View {
        VStack(spacing: Spacing.lg) {
            // Hero Water Container Vessel
            ZStack {
                // Glass Bottle Vessel Rim
                RoundedRectangle(cornerRadius: CornerRadius.xl, style: .continuous)
                    .fill(Color(white: 0.07))
                    .frame(height: 340)
                    .overlay(
                        RoundedRectangle(cornerRadius: CornerRadius.xl, style: .continuous)
                            .stroke(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(0.4),
                                        SectionTheme.hydration.accentColor.opacity(0.5),
                                        Color.white.opacity(0.08)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 2
                            )
                    )
                    .shadow(color: SectionTheme.hydration.accentColor.opacity(0.3), radius: 24, x: 0, y: 10)
                
                // Tilt-Responsive Liquid Wave Canvas
                TimelineView(.animation) { timeline in
                    let time = timeline.date.timeIntervalSinceReferenceDate
                    let phase = time * 2.8
                    let rawTilt = motion.roll + manualTilt
                    let tiltAngle = reduceMotion ? 0.0 : max(-1.2, min(1.2, rawTilt))
                    
                    Canvas { context, size in
                        let w = size.width
                        let h = size.height
                        let visualFill = currentMl > 0 ? max(0.05, progress) : 0.015
                        let waterHeight = h * CGFloat(visualFill)
                        let baseY = h - waterHeight
                        
                        var path = Path()
                        path.move(to: CGPoint(x: 0, y: h))
                        path.addLine(to: CGPoint(x: 0, y: baseY))
                        
                        // Wave affected by tilt slope & fluid slosh
                        let step = 3.0
                        for x in stride(from: 0.0, through: w, by: step) {
                            let relX = (x / w) - 0.5
                            let tiltOffset = relX * CGFloat(tiltAngle) * 140.0
                            let sine1 = sin((x / w) * .pi * 3.0 + phase) * 8.0
                            let sine2 = sin((x / w) * .pi * 5.5 + phase * 1.4) * 3.5
                            path.addLine(to: CGPoint(x: x, y: baseY + tiltOffset + CGFloat(sine1 + sine2)))
                        }
                        
                        path.addLine(to: CGPoint(x: w, y: h))
                        path.closeSubpath()
                        
                        let gradient = Gradient(colors: [
                            SectionTheme.hydration.accentColor,
                            SectionTheme.hydration.secondaryColor,
                            Color(red: 0.05, green: 0.2, blue: 0.6)
                        ])
                        context.fill(path, with: .linearGradient(gradient, startPoint: CGPoint(x: 0, y: baseY), endPoint: CGPoint(x: 0, y: h)))
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: CornerRadius.xl, style: .continuous))
                .animation(.spring(response: 0.65, dampingFraction: 0.7), value: progress)
                .gesture(
                    DragGesture(minimumDistance: 4)
                        .onChanged { value in
                            let normalizedDrag = Double(value.translation.width / 180.0)
                            withAnimation(.interactiveSpring(response: 0.25, dampingFraction: 0.6)) {
                                manualTilt = max(-1.0, min(1.0, normalizedDrag))
                            }
                        }
                        .onEnded { _ in
                            withAnimation(.spring(response: 0.7, dampingFraction: 0.55)) {
                                manualTilt = 0.0
                            }
                        }
                )
                .onAppear {
                    motion.startMotionUpdates()
                }
                .onChange(of: scenePhase) { _, newPhase in
                    if newPhase == .active {
                        motion.startMotionUpdates()
                    }
                }
                
                // Droplet & Ripple Effect
                ZStack {
                    // Falling Droplet
                    Circle()
                        .fill(SectionTheme.hydration.accentColor)
                        .frame(width: 14, height: 14)
                        .offset(y: dropletOffset)
                        .opacity(dropletOpacity)
                    
                    // Concentric Expanding Ripple
                    Circle()
                        .stroke(SectionTheme.hydration.accentColor.opacity(0.8), lineWidth: 2)
                        .frame(width: 60, height: 20)
                        .scaleEffect(rippleScale)
                        .opacity(rippleOpacity)
                        .offset(y: 340 * (0.5 - CGFloat(progress)))
                }
                
                // Overlay Content Inside Glass
                VStack(spacing: Spacing.xs) {
                    HStack {
                        Image(systemName: "drop.fill")
                            .foregroundStyle(SectionTheme.hydration.accentColor)
                        Text("PURE FLUID")
                            .font(.system(size: 11, weight: .black, design: .rounded))
                            .tracking(2.0)
                            .foregroundStyle(Color.white.opacity(0.8))
                        Spacer()
                        Text("\(Int(progress * 100))%")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .contentTransition(.numericText(value: Double(Int(progress * 100))))
                    }
                    .padding(Spacing.lg)
                    
                    Spacer()
                    
                    // Hero Digital Amount
                    VStack(spacing: 2) {
                        Text("\(currentMl)")
                            .font(.heroNumber(54))
                            .foregroundStyle(.white)
                            .contentTransition(.numericText(value: Double(currentMl)))
                            .shadow(color: Color.black.opacity(0.6), radius: 8, x: 0, y: 3)
                        Text("of \(targetMl) ml goal")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.75))
                    }
                    .animation(.spring(response: 0.55, dampingFraction: 0.78), value: currentMl)
                    
                    Spacer()
                    
                    // Device tilt indicator pill
                    Text("Tilt iPhone to shift water surface")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.65))
                        .padding(.horizontal, Spacing.md)
                        .padding(.vertical, Spacing.xxs)
                        .background(.ultraThinMaterial, in: Capsule())
                        .padding(.bottom, Spacing.md)
                }
            }
            .frame(height: 340)
            
            // Quick Drink Action Buttons
            HStack(spacing: Spacing.sm) {
                drinkButton(amount: 250, label: "+250 ml", icon: "cup.and.saucer.fill")
                drinkButton(amount: 500, label: "+500 ml", icon: "waterbottle.fill")
                drinkButton(amount: 750, label: "+750 ml", icon: "figure.strengthtraining.traditional")
            }
        }
        .onAppear {
            MotionManager.shared.startMotionUpdates()
        }
        .onDisappear {
            MotionManager.shared.stopMotionUpdates()
        }
    }
    
    private func drinkButton(amount: Int, label: String, icon: String) -> some View {
        Button {
            triggerDrinkAnimation(amount: amount)
        } label: {
            VStack(spacing: 4) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(SectionTheme.hydration.accentColor)
                Text(label)
                    .font(.system(size: 14, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, Spacing.sm)
            .layeredGlass(accent: SectionTheme.hydration.accentColor, cornerRadius: CornerRadius.md)
        }
        .sensoryFeedback(.impact(weight: .medium), trigger: currentMl)
    }
    
    private func triggerDrinkAnimation(amount: Int) {
        // 1. Drop animation
        dropletOffset = -140
        dropletOpacity = 1.0
        
        withAnimation(.easeIn(duration: 0.35)) {
            dropletOffset = 340 * (0.5 - CGFloat(progress))
        }
        
        // 2. Ripple expand
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.34) {
            dropletOpacity = 0.0
            rippleScale = 0.2
            rippleOpacity = 0.9
            
            withAnimation(.easeOut(duration: 0.6)) {
                rippleScale = 2.4
                rippleOpacity = 0.0
            }
            
            onAddWater(amount)
        }
    }
}

