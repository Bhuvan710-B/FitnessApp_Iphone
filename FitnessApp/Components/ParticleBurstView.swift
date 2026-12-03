import SwiftUI

public struct Particle: Identifiable {
    public let id = UUID()
    var x: Double
    var y: Double
    var vx: Double
    var vy: Double
    var size: Double
    var color: Color
    var opacity: Double
}

public struct ParticleBurstView: View {
    @Binding public var trigger: Bool
    public var accentColor: Color
    public var isGoldPR: Bool
    
    @State private var particles: [Particle] = []
    
    public init(trigger: Binding<Bool>, accentColor: Color = .pink, isGoldPR: Bool = false) {
        self._trigger = trigger
        self.accentColor = accentColor
        self.isGoldPR = isGoldPR
    }
    
    public var body: some View {
        TimelineView(.animation) { timeline in
            Canvas { context, size in
                for p in particles {
                    context.opacity = p.opacity
                    let rect = CGRect(x: p.x - p.size / 2, y: p.y - p.size / 2, width: p.size, height: p.size)
                    context.fill(Path(ellipseIn: rect), with: .color(p.color))
                }
            }
        }
        .allowsHitTesting(false)
        .onChange(of: trigger) { _, newValue in
            if newValue {
                spawnParticles()
            }
        }
    }
    
    private func spawnParticles() {
        var newParticles: [Particle] = []
        let count = isGoldPR ? 45 : 24
        let colors: [Color] = isGoldPR
            ? [Color.yellow, Color.orange, Color(red: 1.0, green: 0.84, blue: 0.0), Color.white]
            : [accentColor, accentColor.opacity(0.8), Color.white, Color.purple]
        
        for _ in 0..<count {
            let angle = Double.random(in: 0...(2 * .pi))
            let speed = Double.random(in: 3...12)
            newParticles.append(
                Particle(
                    x: 40,
                    y: 20,
                    vx: cos(angle) * speed,
                    vy: sin(angle) * speed,
                    size: Double.random(in: 4...9),
                    color: colors.randomElement() ?? accentColor,
                    opacity: 1.0
                )
            )
        }
        self.particles = newParticles
        
        // Animate out
        withAnimation(.easeOut(duration: 0.8)) {
            for i in particles.indices {
                particles[i].x += particles[i].vx * 8
                particles[i].y += particles[i].vy * 8
                particles[i].opacity = 0.0
            }
        }
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.85) {
            trigger = false
            particles.removeAll()
        }
    }
}

