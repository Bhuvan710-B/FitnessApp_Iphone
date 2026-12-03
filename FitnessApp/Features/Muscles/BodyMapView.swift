import SwiftUI

public struct MuscleMapNode: Identifiable {
    public let muscle: MuscleGroup
    public let xFraction: CGFloat // 0.0 to 1.0 inside body map
    public let yFraction: CGFloat
    public let isBackMuscle: Bool
    
    public var id: String { muscle.id }
}

public struct BodyMapView: View {
    public var statuses: [MuscleRecoveryStatus]
    public var onSelectMuscle: (MuscleGroup) -> Void
    
    @State private var isBackView: Bool = false
    @State private var selectedMuscle: MuscleGroup? = nil
    @State private var flipDegrees: Double = 0.0
    
    // Front and Back nodes
    private let frontNodes: [MuscleMapNode] = [
        MuscleMapNode(muscle: .chest, xFraction: 0.5, yFraction: 0.32, isBackMuscle: false),
        MuscleMapNode(muscle: .shoulders, xFraction: 0.28, yFraction: 0.26, isBackMuscle: false),
        MuscleMapNode(muscle: .shoulders, xFraction: 0.72, yFraction: 0.26, isBackMuscle: false),
        MuscleMapNode(muscle: .biceps, xFraction: 0.22, yFraction: 0.38, isBackMuscle: false),
        MuscleMapNode(muscle: .biceps, xFraction: 0.78, yFraction: 0.38, isBackMuscle: false),
        MuscleMapNode(muscle: .core, xFraction: 0.5, yFraction: 0.46, isBackMuscle: false),
        MuscleMapNode(muscle: .legs, xFraction: 0.38, yFraction: 0.68, isBackMuscle: false),
        MuscleMapNode(muscle: .legs, xFraction: 0.62, yFraction: 0.68, isBackMuscle: false),
    ]
    
    private let backNodes: [MuscleMapNode] = [
        MuscleMapNode(muscle: .back, xFraction: 0.5, yFraction: 0.30, isBackMuscle: true),
        MuscleMapNode(muscle: .triceps, xFraction: 0.22, yFraction: 0.36, isBackMuscle: true),
        MuscleMapNode(muscle: .triceps, xFraction: 0.78, yFraction: 0.36, isBackMuscle: true),
        MuscleMapNode(muscle: .glutes, xFraction: 0.5, yFraction: 0.52, isBackMuscle: true),
        MuscleMapNode(muscle: .legs, xFraction: 0.38, yFraction: 0.70, isBackMuscle: true),
        MuscleMapNode(muscle: .legs, xFraction: 0.62, yFraction: 0.70, isBackMuscle: true),
    ]
    
    public init(statuses: [MuscleRecoveryStatus], onSelectMuscle: @escaping (MuscleGroup) -> Void) {
        self.statuses = statuses
        self.onSelectMuscle = onSelectMuscle
    }
    
    public var body: some View {
        VStack(spacing: Spacing.sm) {
            // View Switcher Header
            HStack {
                Text(isBackView ? "POSTERIOR CHAIN (BACK)" : "ANTERIOR CHAIN (FRONT)")
                    .font(.system(size: 11, weight: .black, design: .rounded))
                    .tracking(1.5)
                    .foregroundStyle(SectionTheme.muscles.accentColor)
                
                Spacer()
                
                Button {
                    withAnimation(.spring(response: 0.6, dampingFraction: 0.75)) {
                        isBackView.toggle()
                        flipDegrees += 180.0
                    }
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                        Text(isBackView ? "Flip to Front" : "Flip to Back")
                    }
                    .font(.system(size: 11, weight: .bold, design: .rounded))
                    .padding(.horizontal, Spacing.sm)
                    .padding(.vertical, Spacing.xxs)
                    .background(SectionTheme.muscles.accentColor.opacity(0.18))
                    .foregroundStyle(SectionTheme.muscles.accentColor)
                    .clipShape(Capsule())
                }
            }
            .padding(.horizontal, Spacing.xs)
            
            // 3D Flippable Interactive Body Canvas
            ZStack {
                // Silhouetted Anatomical Mannequin Figure
                RoundedRectangle(cornerRadius: CornerRadius.xl, style: .continuous)
                    .fill(Color(white: 0.08))
                    .frame(height: 320)
                
                // Stylized Wireframe Silhouette
                VStack(spacing: 6) {
                    Circle()
                        .stroke(Color.white.opacity(0.2), lineWidth: 2)
                        .frame(width: 44, height: 44)
                    Capsule()
                        .stroke(Color.white.opacity(0.2), lineWidth: 2)
                        .frame(width: 100, height: 110)
                    HStack(spacing: 20) {
                        Capsule()
                            .stroke(Color.white.opacity(0.2), lineWidth: 2)
                            .frame(width: 32, height: 120)
                        Capsule()
                            .stroke(Color.white.opacity(0.2), lineWidth: 2)
                            .frame(width: 32, height: 120)
                    }
                }
                .opacity(0.25)
                
                // Interactive Muscle Nodes
                GeometryReader { geo in
                    let activeNodes = isBackView ? backNodes : frontNodes
                    ForEach(Array(activeNodes.enumerated()), id: \.offset) { index, node in
                        let status = statuses.first(where: { $0.muscle == node.muscle })
                        let recovery = status?.recoveryPercentage ?? 1.0
                        let isSelected = selectedMuscle == node.muscle
                        
                        muscleNodeView(node: node, recovery: recovery, isSelected: isSelected)
                            .position(
                                x: geo.size.width * node.xFraction,
                                y: geo.size.height * node.yFraction
                            )
                            .onTapGesture {
                                withAnimation(.spring(response: 0.35, dampingFraction: 0.6)) {
                                    selectedMuscle = node.muscle
                                    onSelectMuscle(node.muscle)
                                }
                            }
                    }
                }
            }
            .frame(height: 320)
            .rotation3DEffect(
                .degrees(flipDegrees),
                axis: (x: 0.0, y: 1.0, z: 0.0),
                perspective: 0.7
            )
            .layeredGlass(accent: SectionTheme.muscles.accentColor, cornerRadius: CornerRadius.xl)
            
            // Recovery Legend
            HStack(spacing: Spacing.md) {
                HStack(spacing: 4) {
                    Circle().fill(Color.green).frame(width: 8, height: 8)
                    Text("Ready (>85%)")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.7))
                }
                HStack(spacing: 4) {
                    Circle().fill(Color.orange).frame(width: 8, height: 8)
                    Text("Recovering")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.7))
                }
                HStack(spacing: 4) {
                    Circle().fill(Color.red).frame(width: 8, height: 8)
                    Text("Fatigued (<50%)")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.7))
                }
            }
            
            // Interactive Muscle Inspection HUD
            if let sel = selectedMuscle, let status = statuses.first(where: { $0.muscle == sel }) {
                HStack(spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(sel.tintColor.opacity(0.2))
                            .frame(width: 40, height: 40)
                        Image(systemName: sel.systemImage)
                            .foregroundStyle(sel.tintColor)
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text(sel.rawValue)
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                        Text(status.isReadyToTrain ? "Ready to train • Peak readiness" : "\(Int(status.recoveryPercentage * 100))% recovered • Needs rest")
                            .font(.system(size: 11, design: .rounded))
                            .foregroundStyle(status.isReadyToTrain ? Color.green : Color.orange)
                    }
                    
                    Spacer()
                    
                    Button {
                        onSelectMuscle(sel)
                    } label: {
                        HStack(spacing: 4) {
                            Text("Details")
                            Image(systemName: "chevron.right")
                        }
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(sel.tintColor.opacity(0.2), in: Capsule())
                        .foregroundStyle(sel.tintColor)
                    }
                }
                .padding(10)
                .background(Color.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 12))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(sel.tintColor.opacity(0.3), lineWidth: 1))
                .transition(.scale.combined(with: .opacity))
            }
        }
    }
    
    private func muscleNodeView(node: MuscleMapNode, recovery: Double, isSelected: Bool) -> some View {
        let isRecovered = recovery >= 0.85
        let glowColor: Color = isRecovered ? .green : (recovery >= 0.5 ? .orange : .red)
        
        return ZStack {
            // Pulsing Halo when selected
            if isSelected {
                Circle()
                    .stroke(glowColor, lineWidth: 2)
                    .frame(width: 44, height: 44)
                    .scaleEffect(1.2)
            }
            
            // Glow Circle
            Circle()
                .fill(glowColor.opacity(isRecovered ? 0.35 : 0.18))
                .frame(width: 34, height: 34)
                .shadow(color: glowColor.opacity(isRecovered ? 0.8 : 0.3), radius: isRecovered ? 8 : 2)
            
            VStack(spacing: 0) {
                Image(systemName: node.muscle.systemImage)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(glowColor)
                Text("\(Int(recovery * 100))%")
                    .font(.system(size: 8, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
            }
        }
        .rotation3DEffect(.degrees(-flipDegrees), axis: (x: 0.0, y: 1.0, z: 0.0))
        .scaleEffect(isSelected ? 1.18 : 1.0)
    }
}

