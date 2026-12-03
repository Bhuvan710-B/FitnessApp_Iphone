import SwiftUI

public struct SetRowView: View {
    @Bindable public var setRecord: SetRecord
    public var ghostSet: GhostSet? = nil
    public var onCompleteSet: (Bool) -> Void // (isPR)
    public var onParamChange: (() -> Void)?
    
    @State private var triggerBurst: Bool = false
    @State private var isGoldPR: Bool = false
    @State private var isExpanded: Bool = false
    
    public init(
        setRecord: SetRecord,
        ghostSet: GhostSet? = nil,
        isInitiallyExpanded: Bool = false,
        onCompleteSet: @escaping (Bool) -> Void,
        onParamChange: (() -> Void)? = nil
    ) {
        self.setRecord = setRecord
        self.ghostSet = ghostSet
        self._isExpanded = State(initialValue: isInitiallyExpanded)
        self.onCompleteSet = onCompleteSet
        self.onParamChange = onParamChange
    }
    
    // Ghost deltas for this set
    private var repsDelta: Int {
        guard let ghost = ghostSet else { return 0 }
        return setRecord.reps - ghost.reps
    }
    
    private var volumeDelta: Double {
        guard let ghost = ghostSet else { return 0 }
        return setRecord.volumeKg - ghost.volumeKg
    }
    
    private var ghostChipText: String {
        guard let ghost = ghostSet else { return "" }
        if setRecord.isWarmup {
            return "Warm-up"
        }
        if volumeDelta > 0 {
            if repsDelta > 0 && setRecord.weightKg == ghost.weightKg {
                return "+\(repsDelta) rep"
            } else {
                return "+\(Int(volumeDelta)) kg vol"
            }
        } else if volumeDelta == 0 {
            return "Level"
        } else {
            let absReps = abs(repsDelta)
            if absReps > 0 && setRecord.weightKg == ghost.weightKg {
                return "Ghost +\(absReps)"
            } else {
                return "Ghost +\(Int(abs(volumeDelta))) kg"
            }
        }
    }
    
    private var ghostChipColor: Color {
        if setRecord.isWarmup { return Color.purple }
        if volumeDelta > 0 { return Color(red: 1.0, green: 0.45, blue: 0.15) }
        if volumeDelta == 0 { return Color.yellow }
        return Color.cyan
    }
    
    public var body: some View {
        VStack(spacing: 4) {
            // Main Interactive Set Controls Row
            HStack(spacing: 8) {
                // Set number badge (tap toggles expansion)
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        isExpanded.toggle()
                    }
                } label: {
                    ZStack {
                        Circle()
                            .fill(setRecord.isCompleted ? SectionTheme.workouts.accentColor.opacity(0.25) : Color.white.opacity(0.08))
                            .frame(width: 28, height: 28)
                        Text("\(setRecord.setNumber)")
                            .font(.system(size: 12, weight: .black, design: .rounded))
                            .foregroundStyle(setRecord.isCompleted ? SectionTheme.workouts.accentColor : .white)
                    }
                }
                .buttonStyle(.plain)
                
                // Weight input
                HStack(spacing: 2) {
                    TextField("0", value: $setRecord.weightKg, format: .number)
                        .keyboardType(.decimalPad)
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .multilineTextAlignment(.center)
                        .frame(width: 44)
                        .padding(.vertical, 5)
                        .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 6))
                        .accessibilityLabel("Weight in kilograms for set \(setRecord.setNumber)")
                        .onChange(of: setRecord.weightKg) { _, newVal in
                            if newVal < 0 {
                                setRecord.weightKg = 0
                            } else if newVal > 1000 {
                                setRecord.weightKg = 1000
                            }
                            onParamChange?()
                        }
                    Text("kg")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.5))
                        .fixedSize()
                }
                
                // Rep Counter Ticker with Haptics
                HStack(spacing: 2) {
                    Button {
                        if setRecord.reps > 1 {
                            setRecord.reps -= 1
                            onParamChange?()
                        }
                    } label: {
                        Image(systemName: "minus")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(Color.white.opacity(0.7))
                            .frame(width: 18, height: 24)
                            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 4))
                    }
                    .accessibilityLabel("Decrease reps")
                    .sensoryFeedback(.impact(weight: .light), trigger: setRecord.reps)
                    
                    Text("\(setRecord.reps)")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .frame(width: 22)
                        .contentTransition(.numericText())
                        .accessibilityLabel("\(setRecord.reps) reps")
                    
                    Button {
                        if setRecord.reps < 500 {
                            setRecord.reps += 1
                            onParamChange?()
                        }
                    } label: {
                        Image(systemName: "plus")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(Color.white.opacity(0.7))
                            .frame(width: 18, height: 24)
                            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 4))
                    }
                    .accessibilityLabel("Increase reps")
                    .sensoryFeedback(.impact(weight: .light), trigger: setRecord.reps)
                    
                    Text("reps")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.5))
                        .fixedSize()
                }
                
                Spacer()
                
                // PR (Personal Record) Star Toggle
                Button {
                    setRecord.isPR.toggle()
                    HapticFeedbackManager.shared.mediumImpact()
                } label: {
                    Image(systemName: setRecord.isPR ? "trophy.fill" : "trophy")
                        .font(.system(size: 14))
                        .foregroundStyle(setRecord.isPR ? Color.yellow : Color.white.opacity(0.25))
                        .padding(4)
                }
                
                // Completion Button with Particle Burst
                ZStack {
                    Button {
                        withAnimation(.spring(response: 0.35, dampingFraction: 0.65)) {
                            setRecord.isCompleted.toggle()
                            if setRecord.isCompleted {
                                isGoldPR = setRecord.isPR
                                triggerBurst = true
                                HapticFeedbackManager.shared.success()
                                onCompleteSet(setRecord.isPR)
                            } else {
                                HapticFeedbackManager.shared.lightImpact()
                                onParamChange?()
                            }
                        }
                    } label: {
                        Image(systemName: setRecord.isCompleted ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 26))
                            .foregroundStyle(setRecord.isCompleted ? SectionTheme.workouts.accentColor : Color.white.opacity(0.3))
                    }
                    .accessibilityLabel(setRecord.isCompleted ? "Mark set \(setRecord.setNumber) incomplete" : "Complete set \(setRecord.setNumber)")
                    
                    // Particle Burst Overlay
                    ParticleBurstView(
                        trigger: $triggerBurst,
                        accentColor: SectionTheme.workouts.accentColor,
                        isGoldPR: isGoldPR
                    )
                }
            }
            
            // Ghost Comparison Sub-row (Stage G2: "Set 3: 80 x 6 | Ghost 80 x 5 | +1 rep")
            if let ghost = ghostSet, !setRecord.isWarmup {
                Button {
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        isExpanded.toggle()
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "figure.run")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(ghostChipColor)
                        
                        Text("Set \(setRecord.setNumber): \(formatWeight(setRecord.weightKg)) × \(setRecord.reps)")
                            .font(.system(size: 10, weight: .semibold, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.85))
                        
                        Text("|")
                            .font(.system(size: 9))
                            .foregroundStyle(Color.white.opacity(0.3))
                        
                        Text("Ghost \(formatWeight(ghost.weightKg)) × \(ghost.reps)")
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundStyle(Color.cyan)
                        
                        Text("|")
                            .font(.system(size: 9))
                            .foregroundStyle(Color.white.opacity(0.3))
                        
                        Text(ghostChipText)
                            .font(.system(size: 10, weight: .black, design: .rounded))
                            .foregroundStyle(ghostChipColor)
                        
                        Spacer()
                        
                        Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(Color.white.opacity(0.4))
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(ghostChipColor.opacity(0.1), in: RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(ghostChipColor.opacity(0.2), lineWidth: 1))
                }
                .buttonStyle(.plain)
            }
            
            // Expanded Set Details (Stage G2: Rest time race, volume breakdown, warmup toggle)
            if isExpanded {
                VStack(spacing: 6) {
                    Divider().background(Color.white.opacity(0.1))
                    
                    HStack {
                        // Warm-up Set Toggle (Rule G4)
                        Toggle(isOn: $setRecord.isWarmup) {
                            HStack(spacing: 4) {
                                Image(systemName: "flame")
                                    .font(.system(size: 11))
                                    .foregroundStyle(setRecord.isWarmup ? Color.purple : Color.white.opacity(0.5))
                                Text("Warm-up Set (Excluded from Ghost)")
                                    .font(.system(size: 11, weight: .medium, design: .rounded))
                                    .foregroundStyle(setRecord.isWarmup ? Color.purple : Color.white.opacity(0.7))
                            }
                        }
                        .toggleStyle(SwitchToggleStyle(tint: Color.purple))
                        .onChange(of: setRecord.isWarmup) { _, _ in
                            onParamChange?()
                        }
                    }
                    
                    if let ghost = ghostSet, !setRecord.isWarmup {
                        HStack(spacing: 12) {
                            // Weight Delta
                            VStack(alignment: .leading, spacing: 1) {
                                Text("LOAD")
                                    .font(.system(size: 8, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.4))
                                Text("\(formatWeight(setRecord.weightKg)) kg vs \(formatWeight(ghost.weightKg)) kg")
                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                                    .foregroundStyle(.white)
                            }
                            
                            Spacer()
                            
                            // Volume Delta
                            VStack(alignment: .center, spacing: 1) {
                                Text("VOLUME")
                                    .font(.system(size: 8, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.4))
                                let vDelta = Int(volumeDelta)
                                Text("\(vDelta >= 0 ? "+" : "")\(vDelta) kg")
                                    .font(.system(size: 11, weight: .black, design: .rounded))
                                    .foregroundStyle(ghostChipColor)
                            }
                            
                            Spacer()
                            
                            // Rest Time Comparison
                            VStack(alignment: .trailing, spacing: 1) {
                                Text("REST TARGET")
                                    .font(.system(size: 8, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.4))
                                Text("\(setRecord.restSeconds)s (Ghost: \(ghost.restSeconds)s)")
                                    .font(.system(size: 11, weight: .semibold, design: .rounded))
                                    .foregroundStyle(Color.cyan)
                            }
                        }
                        .padding(.horizontal, 4)
                        .padding(.vertical, 2)
                    }
                }
                .padding(8)
                .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 10))
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.vertical, 2)
    }
    
    private func formatWeight(_ weight: Double) -> String {
        if weight.rounded() == weight {
            return "\(Int(weight))"
        }
        return String(format: "%g", weight)
    }
}
