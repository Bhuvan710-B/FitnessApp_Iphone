import SwiftUI

// MARK: - Ember Spark Particle Model
private struct EmberSpark: Identifiable {
    let id: UUID = UUID()
    var x: CGFloat
    var y: CGFloat
    var vx: CGFloat
    var vy: CGFloat
    var size: CGFloat
    var alpha: Double
    var life: Double
    var maxLife: Double
    var color: Color
    var isZzz: Bool = false
}

// MARK: - Living Ember Companion View
public struct EmberView: View {
    public let stage: EmberStage
    public let mood: EmberMood
    public let event: EmberAnimationEvent
    public var forceReduceMotion: Bool = false
    public var size: CGFloat = 220
    public var onTouch: (() -> Void)? = nil
    
    @Environment(\.accessibilityReduceMotion) private var systemReduceMotion
    
    // Interactive touch & gesture state
    @State private var dragLocation: CGPoint? = nil
    @State private var isTouching: Bool = false
    @State private var isLongPressing: Bool = false
    @State private var squishX: CGFloat = 1.0
    @State private var squishY: CGFloat = 1.0
    @State private var brightGlowBoost: Double = 0.0
    
    // Blinking timer state
    @State private var eyeBlinkProgress: Double = 0.0
    @State private var nextBlinkTime: Double = 2.0
    
    // Particle pool capped at 60
    @State private var particles: [EmberSpark] = []
    @State private var lastUpdateTime: Double = 0.0
    
    // Celebration / Evolution animation state
    @State private var celebrateSpin: Double = 0.0
    @State private var evolveShockwaveRadius: CGFloat = 0.0
    @State private var evolveShockwaveAlpha: Double = 0.0
    @State private var evolveFlashAlpha: Double = 0.0
    @State private var evolveScale: CGFloat = 1.0
    
    private var isMotionReduced: Bool {
        systemReduceMotion || forceReduceMotion
    }
    
    public init(
        stage: EmberStage = .flame,
        mood: EmberMood = .energized,
        event: EmberAnimationEvent = .idle,
        forceReduceMotion: Bool = false,
        size: CGFloat = 220,
        onTouch: (() -> Void)? = nil
    ) {
        self.stage = stage
        self.mood = mood
        self.event = event
        self.forceReduceMotion = forceReduceMotion
        self.size = size
        self.onTouch = onTouch
    }
    
    public var body: some View {
        TimelineView(.animation(minimumInterval: isMotionReduced ? 1.0 : 1.0 / 60.0)) { timeline in
            let date = timeline.date
            let time = isMotionReduced ? 0.0 : date.timeIntervalSinceReferenceDate
            
            GeometryReader { geo in
                let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2 + 10)
                
                ZStack {
                    // Ambient backlight aura
                    RadialGradient(
                        colors: [
                            mood.midColor.opacity(ambientGlowOpacity),
                            mood.outerColor.opacity(ambientGlowOpacity * 0.4),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 10,
                        endRadius: (size / 1.5) * (1.0 + brightGlowBoost * 0.5)
                    )
                    .blur(radius: 20)
                    .scaleEffect(breathingScale(time: time))
                    
                    // Canvas Flame Body & Particle Embers
                    Canvas { context, canvasSize in
                        drawEmber(
                            context: context,
                            canvasSize: canvasSize,
                            center: center,
                            time: time
                        )
                    }
                    
                    // Evolution Shockwave Effect
                    if evolveShockwaveRadius > 0 && evolveShockwaveAlpha > 0 {
                        Circle()
                            .stroke(Color.white, lineWidth: 3)
                            .frame(width: evolveShockwaveRadius * 2, height: evolveShockwaveRadius * 2)
                            .opacity(evolveShockwaveAlpha)
                            .blur(radius: 2)
                    }
                    
                    // Evolution Flash
                    if evolveFlashAlpha > 0 {
                        Circle()
                            .fill(Color.white)
                            .frame(width: size * 1.5, height: size * 1.5)
                            .opacity(evolveFlashAlpha)
                            .blur(radius: 24)
                    }
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .scaleEffect(x: squishX * evolveScale, y: squishY * evolveScale, anchor: .bottom)
                .rotationEffect(.degrees(celebrateSpin))
                .gesture(touchDragGesture(center: center))
                .onAppear {
                    handleEventTrigger(event)
                }
                .onChange(of: event) { _, newEvent in
                    handleEventTrigger(newEvent)
                }
            }
        }
        .frame(width: size, height: size * 1.15)
    }
    
    // MARK: - Ambient Opacity & Breathing
    private var ambientGlowOpacity: Double {
        let base: Double
        switch mood {
        case .energized: base = 0.55
        case .hydrated: base = 0.45
        case .thirsty: base = 0.22
        case .hungry: base = 0.38
        case .sleepy: base = 0.15
        case .hyped: base = 0.75
        }
        return min(1.0, base + brightGlowBoost * 0.4)
    }
    
    private func breathingScale(time: Double) -> CGFloat {
        if isMotionReduced { return 1.0 }
        // 3.5s cycle ease in-out breathing
        let breathCycle = sin(time * (2.0 * .pi / 3.5))
        let amplitude: CGFloat = (event == .breathe) ? 0.12 : 0.04
        return 1.0 + breathCycle * amplitude
    }
    
    // MARK: - Drawing Pipeline in Canvas
    private func drawEmber(
        context: GraphicsContext,
        canvasSize: CGSize,
        center: CGPoint,
        time: Double
    ) {
        let speed = mood.flickerSpeed
        let baseScale = stage.baseScale
        let breath = breathingScale(time: time)
        
        // 1. Draw Starfire Orbiting Celestial Rings (Stage 6)
        if stage == .starfire {
            drawStarfireHalo(context: context, center: center, time: time)
        }
        
        // 2. Draw Blaze Orbiting Sparks (Stage 4)
        if stage == .blaze {
            drawBlazeOrbiters(context: context, center: center, time: time)
        }
        
        // 3. Draw Flame Layers (3-5 soft curved teardrop shells)
        let layerCount = (stage == .spark) ? 2 : (stage == .blaze || stage == .inferno ? 4 : 3)
        
        // Posture lean (Hungry leans unevenly, Lift pumps upward, Sleep sinks)
        var postureLean: CGFloat = 0.0
        if mood == .hungry {
            postureLean = CGFloat(sin(time * 1.8) * 12.0)
        } else if event == .rest {
            postureLean = CGFloat(sin(time * 0.8) * 4.0)
        }
        
        // Draw from outermost (largest, deepest color) to innermost (smallest, white-hot core)
        for layerIndex in (0..<layerCount).reversed() {
            let layerProgress = Double(layerIndex) / Double(max(1, layerCount - 1)) // 1.0 is outer, 0.0 is inner core
            let layerScale = (0.52 + layerProgress * 0.48) * baseScale * breath
            let layerColor = colorForLayer(layerProgress: layerProgress)
            let layerBlur = CGFloat(layerProgress * 10.0 + 3.0)
            
            var path = Path()
            buildLayerTeardrop(
                path: &path,
                center: center,
                layerProgress: layerProgress,
                scale: layerScale,
                time: time * speed,
                postureLean: postureLean,
                stage: stage
            )
            
            // Draw blurred radiant shadow for luminous flame aura
            var shadowContext = context
            shadowContext.addFilter(.blur(radius: layerBlur))
            shadowContext.fill(path, with: .color(layerColor.opacity(0.85)))
            
            // Fill crisp layer
            context.fill(path, with: .color(layerColor))
        }
        
        // 4. Draw Eyes (Stages 2 to 6)
        if stage.hasEyes && event != .sleep && mood != .sleepy {
            drawEyes(context: context, center: center, time: time, breath: breath)
        } else if stage.hasEyes && (event == .sleep || mood == .sleepy) {
            drawSleepingEyes(context: context, center: center, breath: breath)
        }
        
        // 5. Draw Rising Spark Particles
        drawParticles(context: context, center: center, time: time)
    }
    
    // MARK: - Layer Color Interpolation
    private func colorForLayer(layerProgress: Double) -> Color {
        // layerProgress: 0.0 = Inner Core (hot), 0.5 = Mid, 1.0 = Outer (deep rim)
        if layerProgress < 0.45 {
            let t = layerProgress / 0.45
            return interpolate(from: mood.coreColor, to: mood.midColor, fraction: t)
        } else {
            let t = (layerProgress - 0.45) / 0.55
            return interpolate(from: mood.midColor, to: mood.outerColor, fraction: t)
        }
    }
    
    private func interpolate(from: Color, to: Color, fraction: Double) -> Color {
        let f = CGFloat(max(0.0, min(1.0, fraction)))
        let uiFrom = UIColor(from)
        let uiTo = UIColor(to)
        
        var r1: CGFloat = 0, g1: CGFloat = 0, b1: CGFloat = 0, a1: CGFloat = 0
        var r2: CGFloat = 0, g2: CGFloat = 0, b2: CGFloat = 0, a2: CGFloat = 0
        
        uiFrom.getRed(&r1, green: &g1, blue: &b1, alpha: &a1)
        uiTo.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        
        return Color(
            .sRGB,
            red: Double(r1 * (1.0 - f) + r2 * f),
            green: Double(g1 * (1.0 - f) + g2 * f),
            blue: Double(b1 * (1.0 - f) + b2 * f),
            opacity: Double(a1 * (1.0 - f) + a2 * f)
        )
    }
    
    // MARK: - Teardrop Contour with Layered Sine Noise
    private func buildLayerTeardrop(
        path: inout Path,
        center: CGPoint,
        layerProgress: Double,
        scale: CGFloat,
        time: Double,
        postureLean: CGFloat,
        stage: EmberStage
    ) {
        let flameH = size * 0.58 * scale
        let flameW = size * 0.38 * scale
        let phase = layerProgress * 1.6
        
        // Harmonic smooth sine noise on control points (layered frequencies, organic motion)
        let noiseLeft = sin(time * 2.2 + phase) * 8.0 + sin(time * 4.4 + phase * 2.0) * 3.5
        let noiseRight = cos(time * 2.5 + phase) * 8.0 + cos(time * 3.9 + phase * 2.0) * 3.5
        let tipWiggleX = sin(time * 2.9 + phase) * 11.0 + sin(time * 5.2) * 5.0 + postureLean
        let tipWiggleY = cos(time * 2.1 + phase) * 6.0
        
        let bottom = CGPoint(x: center.x, y: center.y + flameH * 0.42)
        let tip = CGPoint(x: center.x + tipWiggleX, y: center.y - flameH * 0.58 + tipWiggleY)
        
        path.move(to: bottom)
        
        // Left curve: plump bulbous base curving gently inwards to a tapered tip
        let ctrlLeft1 = CGPoint(
            x: center.x - flameW * 0.95 + noiseLeft,
            y: center.y + flameH * 0.28
        )
        let ctrlLeft2 = CGPoint(
            x: center.x - flameW * 0.52 + noiseLeft * 0.7,
            y: center.y - flameH * 0.18
        )
        path.addCurve(to: tip, control1: ctrlLeft1, control2: ctrlLeft2)
        
        // Right curve
        let ctrlRight2 = CGPoint(
            x: center.x + flameW * 0.52 + noiseRight * 0.7,
            y: center.y - flameH * 0.18
        )
        let ctrlRight1 = CGPoint(
            x: center.x + flameW * 0.95 + noiseRight,
            y: center.y + flameH * 0.28
        )
        path.addCurve(to: bottom, control1: ctrlRight2, control2: ctrlRight1)
        path.closeSubpath()
    }
    
    // MARK: - Eyes Drawing & Gaze Tracking
    private func drawEyes(
        context: GraphicsContext,
        center: CGPoint,
        time: Double,
        breath: CGFloat
    ) {
        let eyeY = center.y - (size * 0.05 * breath)
        let eyeSpacing: CGFloat = size * 0.11 * stage.baseScale
        let leftEyeCenter = CGPoint(x: center.x - eyeSpacing, y: eyeY)
        let rightEyeCenter = CGPoint(x: center.x + eyeSpacing, y: eyeY)
        
        // Gaze tracking offset toward touch drag point
        var gazeX: CGFloat = 0.0
        var gazeY: CGFloat = 0.0
        if let drag = dragLocation {
            let dx = drag.x - center.x
            let dy = drag.y - center.y
            let dist = sqrt(dx * dx + dy * dy)
            let maxGaze: CGFloat = 4.0
            if dist > 0 {
                gazeX = (dx / dist) * min(maxGaze, dist * 0.1)
                gazeY = (dy / dist) * min(maxGaze, dist * 0.1)
            }
        }
        
        // Blink logic: periodic irregular blink (every ~2.5 - 4 seconds)
        let blinkCycle = fmod(time, 3.5)
        let isBlinking = blinkCycle > 3.3
        let blinkScaleY: CGFloat = isBlinking ? 0.15 : 1.0
        
        let eyeW: CGFloat = size * 0.05 * stage.baseScale
        let eyeH: CGFloat = size * 0.08 * stage.baseScale * blinkScaleY
        
        // Draw Left Eye
        let leftRect = CGRect(
            x: leftEyeCenter.x - eyeW / 2 + gazeX,
            y: leftEyeCenter.y - eyeH / 2 + gazeY,
            width: eyeW,
            height: eyeH
        )
        // Draw Right Eye
        let rightRect = CGRect(
            x: rightEyeCenter.x - eyeW / 2 + gazeX,
            y: rightEyeCenter.y - eyeH / 2 + gazeY,
            width: eyeW,
            height: eyeH
        )
        
        // Glowing white-hot eye shader
        context.fill(Ellipse().path(in: leftRect), with: .color(Color.white.opacity(0.95)))
        context.fill(Ellipse().path(in: rightRect), with: .color(Color.white.opacity(0.95)))
        
        // Inner pupil tint
        let pupilW = eyeW * 0.4
        let pupilH = eyeH * 0.5
        let leftPupilRect = CGRect(
            x: leftRect.midX - pupilW / 2 + gazeX * 0.3,
            y: leftRect.midY - pupilH / 2 + gazeY * 0.3,
            width: pupilW,
            height: pupilH
        )
        let rightPupilRect = CGRect(
            x: rightRect.midX - pupilW / 2 + gazeX * 0.3,
            y: rightRect.midY - pupilH / 2 + gazeY * 0.3,
            width: pupilW,
            height: pupilH
        )
        context.fill(Ellipse().path(in: leftPupilRect), with: .color(mood.outerColor.opacity(0.8)))
        context.fill(Ellipse().path(in: rightPupilRect), with: .color(mood.outerColor.opacity(0.8)))
    }
    
    // Sleeping eyes (closed curved arcs)
    private func drawSleepingEyes(context: GraphicsContext, center: CGPoint, breath: CGFloat) {
        let eyeY = center.y - (size * 0.03 * breath)
        let eyeSpacing: CGFloat = size * 0.11 * stage.baseScale
        let eyeW: CGFloat = size * 0.05 * stage.baseScale
        
        for side in [-1.0, 1.0] {
            let ex = center.x + CGFloat(side) * eyeSpacing
            var path = Path()
            path.move(to: CGPoint(x: ex - eyeW * 0.6, y: eyeY))
            path.addQuadCurve(
                to: CGPoint(x: ex + eyeW * 0.6, y: eyeY),
                control: CGPoint(x: ex, y: eyeY + 5)
            )
            context.stroke(path, with: .color(Color.white.opacity(0.7)), lineWidth: 2)
        }
    }
    
    // MARK: - Particles Drawing
    private func drawParticles(context: GraphicsContext, center: CGPoint, time: Double) {
        if isMotionReduced { return }
        
        // Simple harmonic drifting spark motes
        let sparkCount = min(24, Int(mood.sparkSpawnRate))
        for i in 0..<sparkCount {
            let seed = Double(i) * 137.5
            let cycleTime = fmod(time * 0.8 + seed, 2.0)
            let progress = cycleTime / 2.0
            
            let angle = (Double(i) / Double(sparkCount)) * 2.0 * .pi
            let spawnRadius = size * 0.15 * stage.baseScale
            let driftX = sin(time * 3.0 + Double(i)) * 14.0
            let startX = center.x + CGFloat(cos(angle) * spawnRadius)
            let startY = center.y + size * 0.1
            
            let posX = startX + CGFloat(driftX) * CGFloat(progress)
            let posY = startY - CGFloat(progress * Double(size * 0.75))
            
            let sparkSize: CGFloat = (1.0 - CGFloat(progress)) * (mood == .hyped ? 5.5 : 3.5)
            let alpha = (1.0 - progress) * (mood == .hyped ? 0.95 : 0.75)
            
            let sparkRect = CGRect(x: posX - sparkSize / 2, y: posY - sparkSize / 2, width: sparkSize, height: sparkSize)
            context.fill(Circle().path(in: sparkRect), with: .color(mood.coreColor.opacity(alpha)))
        }
    }
    
    // MARK: - Stage 6: Starfire Celestial Ring
    private func drawStarfireHalo(context: GraphicsContext, center: CGPoint, time: Double) {
        let haloRadius = size * 0.48
        let tiltY = haloRadius * 0.35
        let rotation = time * 0.8
        
        var ringPath = Path()
        ringPath.addEllipse(in: CGRect(
            x: center.x - haloRadius,
            y: center.y - size * 0.2 - tiltY / 2,
            width: haloRadius * 2,
            height: tiltY
        ))
        
        var haloContext = context
        haloContext.stroke(
            ringPath,
            with: .color(Color(red: 1.0, green: 0.95, blue: 0.7).opacity(0.85)),
            lineWidth: 2.5
        )
        haloContext.addFilter(.blur(radius: 6))
        haloContext.stroke(
            ringPath,
            with: .color(Color.white.opacity(0.6)),
            lineWidth: 4
        )
    }
    
    // MARK: - Stage 4: Blaze Orbiters
    private func drawBlazeOrbiters(context: GraphicsContext, center: CGPoint, time: Double) {
        for orbIdx in 0..<3 {
            let offset = Double(orbIdx) * (2.0 * .pi / 3.0)
            let orbAngle = time * 1.8 + offset
            let orbitX = center.x + CGFloat(cos(orbAngle)) * (size * 0.36)
            let orbitY = center.y + CGFloat(sin(orbAngle)) * (size * 0.16) - size * 0.05
            
            let orbRect = CGRect(x: orbitX - 4, y: orbitY - 4, width: 8, height: 8)
            context.fill(Circle().path(in: orbRect), with: .color(mood.coreColor))
        }
    }
    
    // MARK: - Gestures & Interactions
    private func touchDragGesture(center: CGPoint) -> some Gesture {
        DragGesture(minimumDistance: 0)
            .onChanged { val in
                dragLocation = val.location
                if !isTouching {
                    isTouching = true
                    playTapSquish()
                    onTouch?()
                }
            }
            .onEnded { _ in
                isTouching = false
                withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) {
                    dragLocation = nil
                    squishX = 1.0
                    squishY = 1.0
                    brightGlowBoost = 0.0
                }
            }
    }
    
    private func playTapSquish() {
        HapticFeedbackManager.shared.lightImpact()
        if isMotionReduced { return }
        
        withAnimation(.spring(response: 0.3, dampingFraction: 0.5)) {
            squishX = 1.18
            squishY = 0.82
            brightGlowBoost = 0.5
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.14) {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) {
                squishX = 0.94
                squishY = 1.08
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.32) {
            withAnimation(.spring(response: 0.8, dampingFraction: 0.85)) {
                squishX = 1.0
                squishY = 1.0
                brightGlowBoost = 0.0
            }
        }
    }
    
    // MARK: - Event Triggers
    private func handleEventTrigger(_ evt: EmberAnimationEvent) {
        if isMotionReduced { return }
        
        switch evt {
        case .idle:
            withAnimation(.spring(response: 0.8, dampingFraction: 0.85)) {
                squishX = 1.0
                squishY = 1.0
                brightGlowBoost = 0.0
            }
            
        case .breathe:
            withAnimation(.easeInOut(duration: 1.75)) {
                squishX = 1.08
                squishY = 1.08
                brightGlowBoost = 0.4
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.75) {
                withAnimation(.easeInOut(duration: 1.75)) {
                    squishX = 1.0
                    squishY = 1.0
                    brightGlowBoost = 0.0
                }
            }
            
        case .lift:
            HapticFeedbackManager.shared.mediumImpact()
            withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) {
                squishX = 0.88
                squishY = 1.2
                brightGlowBoost = 0.6
            }
            
        case .rest:
            withAnimation(.spring(response: 0.8, dampingFraction: 0.85)) {
                squishX = 1.06
                squishY = 0.92
                brightGlowBoost = -0.2
            }
            
        case .celebrate:
            HapticFeedbackManager.shared.success()
            withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) {
                squishX = 1.15
                squishY = 1.15
                celebrateSpin = 360
                brightGlowBoost = 0.8
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                withAnimation(.spring(response: 0.8, dampingFraction: 0.85)) {
                    celebrateSpin = 0
                    squishX = 1.0
                    squishY = 1.0
                    brightGlowBoost = 0.0
                }
            }
            
        case .evolve:
            playEvolutionSequence()
            
        case .sleep:
            withAnimation(.easeInOut(duration: 1.0)) {
                squishX = 0.85
                squishY = 0.75
                brightGlowBoost = -0.4
            }
        }
    }
    
    private func playEvolutionSequence() {
        HapticFeedbackManager.shared.heavyImpact()
        
        // 1. Compress to intense point
        withAnimation(.easeInOut(duration: 0.8)) {
            evolveScale = 0.2
            brightGlowBoost = 1.0
        }
        
        // 2. White flash & Expanding shockwave ring
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            HapticFeedbackManager.shared.success()
            evolveFlashAlpha = 0.95
            evolveShockwaveRadius = 20
            evolveShockwaveAlpha = 1.0
            
            withAnimation(.easeOut(duration: 1.2)) {
                evolveFlashAlpha = 0.0
                evolveShockwaveRadius = size * 1.2
                evolveShockwaveAlpha = 0.0
            }
            
            // 3. New form springs in with burst
            withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) {
                evolveScale = 1.25
            }
            
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                withAnimation(.spring(response: 0.8, dampingFraction: 0.85)) {
                    evolveScale = 1.0
                    brightGlowBoost = 0.0
                }
            }
        }
    }
}
