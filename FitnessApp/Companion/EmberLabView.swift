import SwiftUI

public struct EmberLabView: View {
    @Environment(\.dismiss) private var dismiss
    
    @State private var selectedStage: EmberStage = .flame
    @State private var selectedMood: EmberMood = .energized
    @State private var currentEvent: EmberAnimationEvent = .idle
    @State private var reduceMotionPreview: Bool = false
    @State private var touchCount: Int = 0
    @State private var labNotes: String = "Tap or drag finger over Ember to test gaze & squish physics."
    
    public init() {}
    
    public var body: some View {
        NavigationStack {
            ZStack {
                // Background dark canvas with ambient glow
                Color(hex: "#06070B")
                    .ignoresSafeArea()
                
                // Subtle glowing background mesh
                RadialGradient(
                    colors: [
                        selectedMood.midColor.opacity(0.18),
                        selectedMood.outerColor.opacity(0.08),
                        Color.clear
                    ],
                    center: .top,
                    startRadius: 50,
                    endRadius: 400
                )
                .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: Spacing.md) {
                        // Header / Info Pill
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("STAGE B0 // ANIMATION LAB")
                                    .font(.system(size: 10, weight: .black, design: .monospaced))
                                    .tracking(2.0)
                                    .foregroundStyle(selectedMood.midColor)
                                Text("Ember Companion")
                                    .font(.system(size: 22, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                            }
                            Spacer()
                            
                            // Stage Badge
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("STAGE \(selectedStage.rawValue)/6")
                                    .font(.system(size: 11, weight: .black, design: .monospaced))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(selectedMood.outerColor.opacity(0.4), in: Capsule())
                                    .overlay(Capsule().stroke(selectedMood.midColor.opacity(0.5), lineWidth: 1))
                                
                                Text(selectedStage.dayRange)
                                    .font(.system(size: 10, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.5))
                            }
                        }
                        .padding(.horizontal, Spacing.md)
                        .padding(.top, Spacing.xs)
                        
                        // Center Hero: Big Ember in the middle
                        ZStack {
                            // Backdrop pedestal
                            Circle()
                                .fill(
                                    RadialGradient(
                                        colors: [
                                            selectedMood.midColor.opacity(0.25),
                                            selectedMood.outerColor.opacity(0.05),
                                            Color.clear
                                        ],
                                        center: .center,
                                        startRadius: 20,
                                        endRadius: 150
                                    )
                                )
                                .frame(width: 290, height: 290)
                                .blur(radius: 14)
                            
                            EmberView(
                                stage: selectedStage,
                                mood: selectedMood,
                                event: currentEvent,
                                forceReduceMotion: reduceMotionPreview,
                                size: 240,
                                onTouch: {
                                    touchCount += 1
                                    labNotes = "Squish physics triggered! (Tap count: \(touchCount))"
                                }
                            )
                        }
                        .frame(height: 270)
                        
                        // Telemetry & Stage Description
                        VStack(spacing: 4) {
                            Text(selectedStage.title.uppercased())
                                .font(.system(size: 14, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                            Text(selectedStage.description)
                                .font(.system(size: 12, weight: .medium, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.65))
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, Spacing.lg)
                        }
                        
                        // Stage Selector (1 to 6)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Label("EVOLUTION STAGE (1–6)", systemImage: "sparkles")
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color.white.opacity(0.6))
                                Spacer()
                                Text("Stage \(selectedStage.rawValue): \(selectedStage.title)")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundStyle(selectedMood.midColor)
                            }
                            
                            Picker("Stage", selection: $selectedStage) {
                                ForEach(EmberStage.allCases) { stg in
                                    Text("\(stg.rawValue)").tag(stg)
                                }
                            }
                            .pickerStyle(.segmented)
                        }
                        .padding(Spacing.md)
                        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08), lineWidth: 1))
                        .padding(.horizontal, Spacing.md)
                        
                        // Mood Selector
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Label("COMPANION MOOD", systemImage: "waveform.path.ecg")
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color.white.opacity(0.6))
                                Spacer()
                                Text(selectedMood.rawValue)
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundStyle(selectedMood.midColor)
                            }
                            
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(EmberMood.allCases) { mood in
                                        Button {
                                            withAnimation(.spring(response: 0.45, dampingFraction: 0.65)) {
                                                selectedMood = mood
                                            }
                                            HapticFeedbackManager.shared.selection()
                                        } label: {
                                            HStack(spacing: 6) {
                                                Image(systemName: mood.icon)
                                                    .font(.system(size: 11, weight: .bold))
                                                Text(mood.rawValue)
                                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                            }
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 8)
                                            .background(
                                                selectedMood == mood ? mood.midColor : Color.white.opacity(0.07),
                                                in: Capsule()
                                            )
                                            .foregroundStyle(selectedMood == mood ? Color.black : Color.white)
                                        }
                                    }
                                }
                            }
                        }
                        .padding(Spacing.md)
                        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08), lineWidth: 1))
                        .padding(.horizontal, Spacing.md)
                        
                        // Animation Event Buttons
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Label("ANIMATION EVENTS", systemImage: "play.circle.fill")
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color.white.opacity(0.6))
                                Spacer()
                                Text("Active: \(currentEvent.rawValue)")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color.yellow)
                            }
                            
                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                                ForEach(EmberAnimationEvent.allCases) { evt in
                                    Button {
                                        currentEvent = evt
                                        labNotes = "Triggered animation event: \(evt.rawValue)"
                                    } label: {
                                        VStack(spacing: 4) {
                                            Image(systemName: evt.icon)
                                                .font(.system(size: 14, weight: .bold))
                                            Text(evt.rawValue)
                                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                        }
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 10)
                                        .background(
                                            currentEvent == evt ? Color.yellow.opacity(0.25) : Color.white.opacity(0.06),
                                            in: RoundedRectangle(cornerRadius: 12)
                                        )
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12)
                                                .stroke(currentEvent == evt ? Color.yellow : Color.white.opacity(0.08), lineWidth: 1)
                                        )
                                        .foregroundStyle(currentEvent == evt ? Color.yellow : Color.white)
                                    }
                                }
                            }
                        }
                        .padding(Spacing.md)
                        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08), lineWidth: 1))
                        .padding(.horizontal, Spacing.md)
                        
                        // Reduce Motion Toggle & Lab Notes
                        VStack(spacing: Spacing.sm) {
                            Toggle(isOn: $reduceMotionPreview) {
                                HStack(spacing: 8) {
                                    Image(systemName: "figure.walk.motion")
                                        .foregroundStyle(reduceMotionPreview ? Color.orange : Color.white.opacity(0.6))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Preview Reduce Motion")
                                            .font(.system(size: 13, weight: .bold, design: .rounded))
                                            .foregroundStyle(.white)
                                        Text("Tests static flame pose & instant opacity crossfades")
                                            .font(.system(size: 11, design: .rounded))
                                            .foregroundStyle(Color.white.opacity(0.5))
                                    }
                                }
                            }
                            .tint(selectedMood.midColor)
                            
                            Divider()
                                .background(Color.white.opacity(0.1))
                            
                            HStack(spacing: 6) {
                                Image(systemName: "hand.tap.fill")
                                    .font(.system(size: 11))
                                    .foregroundStyle(selectedMood.midColor)
                                Text(labNotes)
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundStyle(Color.white.opacity(0.7))
                                    .lineLimit(2)
                                Spacer()
                            }
                        }
                        .padding(Spacing.md)
                        .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08), lineWidth: 1))
                        .padding(.horizontal, Spacing.md)
                        .padding(.bottom, Spacing.xl)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                }
            }
        }
    }
}
