import SwiftUI

public struct PlateBreakdown {
    public let weight: Double
    public let color: Color
    public let height: CGFloat
    public let count: Int
}

public struct PlateCalculator {
    public static let standardPlates: [(weight: Double, color: Color, height: CGFloat)] = [
        (25.0, Color.red, 90),
        (20.0, Color.blue, 86),
        (15.0, Color.yellow, 78),
        (10.0, Color.green, 68),
        (5.0, Color.white, 58),
        (2.5, Color.gray, 48),
        (1.25, Color(hex: "#A0A0A0"), 42)
    ]
    
    public static func calculate(targetWeight: Double, barWeight: Double = 20.0) -> (perSide: Double, plates: [PlateBreakdown], remainder: Double) {
        guard targetWeight > barWeight else {
            return (0.0, [], 0.0)
        }
        var neededPerSide = (targetWeight - barWeight) / 2.0
        let perSideTotal = neededPerSide
        var result: [PlateBreakdown] = []
        
        for plate in standardPlates {
            if neededPerSide >= plate.weight {
                let count = Int(neededPerSide / plate.weight)
                neededPerSide -= Double(count) * plate.weight
                result.append(PlateBreakdown(weight: plate.weight, color: plate.color, height: plate.height, count: count))
            }
        }
        
        return (perSideTotal, result, neededPerSide)
    }
}

public struct PlateHelperSheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var targetWeight: Double
    @State private var barWeight: Double = 20.0
    public var onApply: ((Double) -> Void)? = nil
    
    private let quickTargets: [Double] = [40, 60, 70, 80, 90, 100, 120, 140]
    
    public init(initialWeight: Double = 80.0, onApply: ((Double) -> Void)? = nil) {
        let startingWeight = initialWeight >= 15.0 ? initialWeight : 20.0
        self._targetWeight = State(initialValue: startingWeight)
        self.onApply = onApply
    }
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: "#06070B").ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: Spacing.lg) {
                        // Target Weight Display & Stepper
                        VStack(spacing: 8) {
                            Text("TARGET WEIGHT")
                                .font(.system(size: 11, weight: .black, design: .monospaced))
                                .foregroundStyle(Color.white.opacity(0.6))
                            
                            HStack(alignment: .firstTextBaseline, spacing: 4) {
                                Text(formatWeight(targetWeight))
                                    .font(.system(size: 52, weight: .black, design: .rounded))
                                    .foregroundStyle(.white)
                                Text("kg")
                                    .font(.system(size: 20, weight: .bold, design: .rounded))
                                    .foregroundStyle(SectionTheme.workouts.accentColor)
                            }
                            
                            // +/- Steppers
                            HStack(spacing: 12) {
                                adjustButton(label: "-5", delta: -5)
                                adjustButton(label: "-2.5", delta: -2.5)
                                adjustButton(label: "+2.5", delta: 2.5)
                                adjustButton(label: "+5", delta: 5)
                            }
                        }
                        .padding(.vertical, Spacing.md)
                        
                        // Visual Barbell Sleeve
                        let calc = PlateCalculator.calculate(targetWeight: targetWeight, barWeight: barWeight)
                        VStack(spacing: 12) {
                            HStack {
                                Text("PER SIDE")
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundStyle(Color.white.opacity(0.6))
                                Spacer()
                                Text("\(formatWeight(calc.perSide)) kg per side")
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundStyle(SectionTheme.workouts.accentColor)
                            }
                            
                            // Barbell Graphic
                            barbellGraphic(plates: calc.plates)
                                .frame(height: 110)
                                .padding(.vertical, 8)
                                .background(Color.black.opacity(0.5), in: RoundedRectangle(cornerRadius: 16))
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.white.opacity(0.08), lineWidth: 1))
                        }
                        .padding(Spacing.md)
                        .layeredGlass(accent: SectionTheme.workouts.accentColor)
                        
                        // Plate breakdown list
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Plates to slide on each side:")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            
                            if calc.plates.isEmpty {
                                Text("Load just the empty \(Int(barWeight)) kg bar.")
                                    .font(.system(size: 13, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.6))
                                    .padding(.vertical, 6)
                            } else {
                                ForEach(calc.plates, id: \.weight) { plate in
                                    HStack(spacing: 12) {
                                        Circle()
                                            .fill(plate.color)
                                            .frame(width: 14, height: 14)
                                        Text("\(plate.count) × \(String(format: "%g", plate.weight)) kg plate")
                                            .font(.system(size: 14, weight: .semibold, design: .rounded))
                                            .foregroundStyle(.white)
                                        Spacer()
                                        Text("\(String(format: "%g", plate.weight * Double(plate.count))) kg")
                                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                                            .foregroundStyle(Color.white.opacity(0.7))
                                    }
                                    .padding(.vertical, 4)
                                }
                            }
                            
                            if calc.remainder > 0.01 {
                                Text("⚠️ Remainder: \(String(format: "%.1f", calc.remainder * 2)) kg not divisible by 1.25 kg plates")
                                    .font(.system(size: 11, weight: .medium, design: .rounded))
                                    .foregroundStyle(Color.yellow)
                                    .padding(.top, 4)
                            }
                        }
                        .padding(Spacing.md)
                        .layeredGlass(accent: SectionTheme.workouts.accentColor)
                        
                        // Barbell weight switcher
                        HStack {
                            Text("Barbell Weight:")
                                .font(.system(size: 13, weight: .semibold, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.8))
                            Spacer()
                            Picker("Bar Weight", selection: $barWeight) {
                                Text("20 kg (Std)").tag(20.0)
                                Text("15 kg (Tech)").tag(15.0)
                            }
                            .pickerStyle(.segmented)
                            .frame(maxWidth: 230)
                        }
                        .padding(.horizontal, Spacing.md)
                        
                        // Quick Presets
                        VStack(alignment: .leading, spacing: 8) {
                            Text("QUICK TARGETS")
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundStyle(Color.white.opacity(0.5))
                            
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(quickTargets, id: \.self) { w in
                                        Button("\(Int(w)) kg") {
                                            targetWeight = w
                                            HapticFeedbackManager.shared.lightImpact()
                                        }
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                        .foregroundStyle(targetWeight == w ? .black : .white)
                                        .padding(.horizontal, 14)
                                        .padding(.vertical, 8)
                                        .background(targetWeight == w ? SectionTheme.workouts.accentColor : Color.white.opacity(0.08), in: Capsule())
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, Spacing.md)
                        
                        // Apply CTA
                        if let onApply = onApply {
                            Button {
                                onApply(targetWeight)
                                HapticFeedbackManager.shared.success()
                                dismiss()
                            } label: {
                                Text("Set Weight to \(formatWeight(targetWeight)) kg")
                                    .font(.system(size: 16, weight: .bold, design: .rounded))
                                    .foregroundStyle(.black)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(SectionTheme.workouts.accentColor, in: Capsule())
                                    .shadow(color: SectionTheme.workouts.accentColor.opacity(0.4), radius: 10, y: 4)
                            }
                            .padding(.horizontal, Spacing.md)
                            .padding(.top, 8)
                        }
                    }
                    .padding(.vertical, Spacing.md)
                }
            }
            .navigationTitle("Plate Calculator")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.system(size: 15, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                }
            }
        }
    }
    
    private func adjustButton(label: String, delta: Double) -> some View {
        Button {
            let next = min(1000.0, max(barWeight, targetWeight + delta))
            targetWeight = next
            HapticFeedbackManager.shared.lightImpact()
        } label: {
            Text(label)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .frame(width: 52, height: 32)
                .background(Color.white.opacity(0.1), in: RoundedRectangle(cornerRadius: 8))
        }
    }
    
    private func formatWeight(_ weight: Double) -> String {
        if weight.rounded() == weight {
            return "\(Int(weight))"
        }
        return String(format: "%g", weight)
    }
    
    private func barbellGraphic(plates: [PlateBreakdown]) -> some View {
        HStack(spacing: 0) {
            // Bar Shaft
            Rectangle()
                .fill(Color(hex: "#707075"))
                .frame(width: 40, height: 12)
            
            // Collar
            Rectangle()
                .fill(Color(hex: "#A0A0A5"))
                .frame(width: 8, height: 32)
            
            // Plates stacked onto sleeve
            HStack(spacing: 2) {
                if plates.isEmpty {
                    Text("No plates")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(Color.white.opacity(0.3))
                        .padding(.horizontal, 10)
                } else {
                    ForEach(plates, id: \.weight) { plate in
                        ForEach(0..<plate.count, id: \.self) { _ in
                            VStack(spacing: 0) {
                                RoundedRectangle(cornerRadius: 3)
                                    .fill(plate.color)
                                    .frame(width: 14, height: plate.height)
                                    .overlay(
                                        Text("\(String(format: "%g", plate.weight))")
                                            .font(.system(size: 7.5, weight: .black))
                                            .lineLimit(1)
                                            .fixedSize()
                                            .foregroundStyle(plate.color == Color.white || plate.color == Color.yellow ? Color.black : Color.white)
                                            .rotationEffect(.degrees(-90))
                                    )
                            }
                        }
                    }
                }
            }
            .padding(.horizontal, 4)
            
            // Remaining Sleeve
            Rectangle()
                .fill(Color(hex: "#505055"))
                .frame(width: 30, height: 14)
            
            Spacer()
        }
        .padding(.horizontal, 20)
    }
}
