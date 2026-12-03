import SwiftUI

public struct FullBodyHydrationView: View {
    let currentMl: Double
    let goalMl: Double
    
    @State private var phase: Double = 0.0
    @State private var selectedOrgan: OrganInfo? = nil
    @State private var pulseBubble: Bool = false
    
    public struct OrganInfo: Identifiable {
        public let id: String
        public let name: String
        public let systemImage: String
        public let saturationPct: Int
        public let benefit: String
        public let status: String
    }
    
    private var progress: Double {
        guard goalMl > 0 else { return 0.0 }
        return min(1.0, max(0.0, currentMl / goalMl))
    }
    
    public init(currentMl: Double, goalMl: Double) {
        self.currentMl = currentMl
        self.goalMl = goalMl
    }
    
    public var body: some View {
        VStack(spacing: 14) {
            // Header stats
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("FULL BODY HYDRATION SCAN")
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .foregroundStyle(SectionTheme.hydration.accentColor)
                        .tracking(1.2)
                    
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        Text("\(Int(progress * 100))%")
                            .font(.system(size: 28, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                            .contentTransition(.numericText())
                        
                        Text("SATURATED")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.55))
                    }
                }
                
                Spacer()
                
                // Status pill
                HStack(spacing: 5) {
                    Circle()
                        .fill(progress >= 0.75 ? Color.green : (progress >= 0.4 ? SectionTheme.hydration.accentColor : Color.orange))
                        .frame(width: 8, height: 8)
                    
                    Text(progress >= 0.75 ? "Optimal" : (progress >= 0.45 ? "Good" : "Hydrate"))
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Color.white.opacity(0.08), in: Capsule())
            }
            
            // Anatomical silhouette canvas with dynamic wave fill
            ZStack {
                // Background grid & glowing depth
                RoundedRectangle(cornerRadius: 22)
                    .fill(Color(red: 0.04, green: 0.06, blue: 0.10).opacity(0.85))
                    .overlay(
                        RoundedRectangle(cornerRadius: 22)
                            .stroke(SectionTheme.hydration.accentColor.opacity(0.2), lineWidth: 1)
                    )
                
                // Human Body Vector Silhouette with animated liquid fill
                TimelineView(.animation) { _ in
                    Canvas { context, size in
                        let w = size.width
                        let h = size.height
                        let bodyPath = makeBodyPath(in: size)
                        
                        // Outline glow
                        context.stroke(
                            bodyPath,
                            with: .color(SectionTheme.hydration.accentColor.opacity(0.35)),
                            lineWidth: 2
                        )
                        
                        // Clip to human body outline
                        context.clip(to: bodyPath)
                        
                        // Dark body silhouette
                        context.fill(
                            bodyPath,
                            with: .color(Color(red: 0.06, green: 0.09, blue: 0.16).opacity(0.95))
                        )
                        
                        // Fluid fill level
                        let waterHeight = h * CGFloat(progress)
                        let waterTopY = h - waterHeight
                        
                        var wavePath = Path()
                        wavePath.move(to: CGPoint(x: 0, y: waterTopY))
                        
                        for x in stride(from: 0, through: w, by: 4) {
                            let sine = sin((x / 30.0) + phase)
                            let y = waterTopY + CGFloat(sine) * 5.0
                            wavePath.addLine(to: CGPoint(x: x, y: y))
                        }
                        
                        wavePath.addLine(to: CGPoint(x: w, y: h))
                        wavePath.addLine(to: CGPoint(x: 0, y: h))
                        wavePath.closeSubpath()
                        
                        let waterGradient = Gradient(colors: [
                            SectionTheme.hydration.accentColor,
                            Color(red: 0.0, green: 0.65, blue: 0.95),
                            Color(red: 0.05, green: 0.35, blue: 0.85)
                        ])
                        
                        context.fill(
                            wavePath,
                            with: .linearGradient(
                                waterGradient,
                                startPoint: CGPoint(x: w / 2, y: waterTopY),
                                endPoint: CGPoint(x: w / 2, y: h)
                            )
                        )
                    }
                }
                .frame(height: 260)
                .onAppear {
                    withAnimation(.linear(duration: 3.0).repeatForever(autoreverses: false)) {
                        phase = .pi * 2
                    }
                }
                
                // Interactive Anatomical Organ Markers
                VStack(spacing: 24) {
                    interactiveMarker(
                        title: "Brain & Focus",
                        organ: "brain",
                        saturation: Int(min(100, progress * 100 + 10)),
                        benefit: "Peak cognition & mental clarity",
                        icon: "brain.head.profile",
                        pctReq: 0.85
                    )
                    
                    interactiveMarker(
                        title: "Heart & Blood",
                        organ: "heart",
                        saturation: Int(min(100, progress * 100 + 12)),
                        benefit: "Optimal plasma & stroke volume",
                        icon: "heart.fill",
                        pctReq: 0.65
                    )
                    
                    interactiveMarker(
                        title: "Muscles & Power",
                        organ: "muscles",
                        saturation: Int(min(100, progress * 100)),
                        benefit: "Prevents cramps & sustains lifting power",
                        icon: "figure.strengthtraining.traditional",
                        pctReq: 0.45
                    )
                    
                    interactiveMarker(
                        title: "Cellular Fluid",
                        organ: "cells",
                        saturation: Int(min(100, progress * 100 + 5)),
                        benefit: "Nutrient transport & metabolic clearance",
                        icon: "drop.fill",
                        pctReq: 0.20
                    )
                }
                .padding(.trailing, 12)
            }
            .frame(height: 260)
            
            // Interactive Selected Organ Detail Card
            if let organ = selectedOrgan {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(SectionTheme.hydration.accentColor.opacity(0.2))
                            .frame(width: 40, height: 40)
                        Image(systemName: organ.systemImage)
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(SectionTheme.hydration.accentColor)
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        HStack {
                            Text(organ.name)
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Spacer()
                            Text("\(organ.saturationPct)% Saturated")
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundStyle(SectionTheme.hydration.accentColor)
                        }
                        Text(organ.benefit)
                            .font(.system(size: 11, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.65))
                    }
                }
                .padding(Spacing.sm)
                .background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: CornerRadius.md))
                .overlay(RoundedRectangle(cornerRadius: CornerRadius.md).stroke(SectionTheme.hydration.accentColor.opacity(0.4), lineWidth: 1))
                .transition(.scale.combined(with: .opacity))
            } else {
                Text("Tap any organ marker to inspect tissue saturation")
                    .font(.system(size: 11, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.45))
                    .padding(.vertical, 2)
            }
        }
        .padding(Spacing.md)
        .layeredGlass(accent: SectionTheme.hydration.accentColor)
    }
    
    private func interactiveMarker(title: String, organ: String, saturation: Int, benefit: String, icon: String, pctReq: Double) -> some View {
        let isMet = progress >= pctReq
        let isSelected = selectedOrgan?.id == organ
        
        return HStack {
            Spacer()
            Button {
                withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
                    if selectedOrgan?.id == organ {
                        selectedOrgan = nil
                    } else {
                        selectedOrgan = OrganInfo(
                            id: organ,
                            name: title,
                            systemImage: icon,
                            saturationPct: saturation,
                            benefit: benefit,
                            status: isMet ? "Hydrated" : "Needs Fluid"
                        )
                    }
                }
                HapticFeedbackManager.shared.lightImpact()
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: icon)
                        .font(.system(size: 11))
                        .foregroundStyle(isMet ? SectionTheme.hydration.accentColor : Color.gray)
                    Text(title)
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .foregroundStyle(isMet ? .white : Color.gray.opacity(0.7))
                    Text("\(saturation)%")
                        .font(.system(size: 10, weight: .black, design: .rounded))
                        .foregroundStyle(isMet ? SectionTheme.hydration.accentColor : Color.gray)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Color.black.opacity(0.75), in: Capsule())
                .overlay(
                    Capsule()
                        .stroke(isSelected ? SectionTheme.hydration.accentColor : (isMet ? SectionTheme.hydration.accentColor.opacity(0.4) : Color.white.opacity(0.1)), lineWidth: isSelected ? 1.5 : 1)
                )
            }
        }
    }
    
    private func makeBodyPath(in size: CGSize) -> Path {
        var path = Path()
        let midX = size.width / 2.0
        let h = size.height
        
        // Head
        let headRadius: CGFloat = 16.0
        let headCenterY: CGFloat = 26.0
        path.addEllipse(in: CGRect(
            x: midX - headRadius,
            y: headCenterY - headRadius,
            width: headRadius * 2,
            height: headRadius * 2
        ))
        
        // Neck & Torso
        let neckY = headCenterY + headRadius + 2
        let shoulderY = neckY + 10
        let chestWidth: CGFloat = 32
        let waistWidth: CGFloat = 22
        let hipWidth: CGFloat = 26
        let armSpan: CGFloat = 48
        
        path.move(to: CGPoint(x: midX - 6, y: neckY))
        path.addLine(to: CGPoint(x: midX - chestWidth, y: shoulderY))
        path.addLine(to: CGPoint(x: midX - armSpan, y: shoulderY + 45))
        path.addLine(to: CGPoint(x: midX - (armSpan - 8), y: shoulderY + 47))
        path.addLine(to: CGPoint(x: midX - chestWidth + 6, y: shoulderY + 40))
        path.addLine(to: CGPoint(x: midX - waistWidth, y: shoulderY + 75))
        path.addLine(to: CGPoint(x: midX - hipWidth, y: shoulderY + 105))
        
        path.addLine(to: CGPoint(x: midX - hipWidth + 4, y: h - 14))
        path.addLine(to: CGPoint(x: midX - 8, y: h - 14))
        path.addLine(to: CGPoint(x: midX, y: shoulderY + 118))
        path.addLine(to: CGPoint(x: midX + 8, y: h - 14))
        path.addLine(to: CGPoint(x: midX + hipWidth - 4, y: h - 14))
        path.addLine(to: CGPoint(x: midX + hipWidth, y: shoulderY + 105))
        
        path.addLine(to: CGPoint(x: midX + waistWidth, y: shoulderY + 75))
        path.addLine(to: CGPoint(x: midX + chestWidth - 6, y: shoulderY + 40))
        path.addLine(to: CGPoint(x: midX + (armSpan - 8), y: shoulderY + 47))
        path.addLine(to: CGPoint(x: midX + armSpan, y: shoulderY + 45))
        path.addLine(to: CGPoint(x: midX + chestWidth, y: shoulderY))
        path.addLine(to: CGPoint(x: midX + 6, y: neckY))
        path.closeSubpath()
        
        return path
    }
}
