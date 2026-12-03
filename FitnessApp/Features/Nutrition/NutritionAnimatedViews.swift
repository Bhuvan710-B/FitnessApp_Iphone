import SwiftUI

// MARK: - Animated Plate / Bowl Illustration
public struct PlateIllustrationView: View {
    public var proteinGrams: Double
    public var carbsGrams: Double
    public var fatGrams: Double
    public var targetCalories: Int
    public var currentCalories: Int
    
    @State private var animatePlate: Bool = false
    
    public init(
        proteinGrams: Double,
        carbsGrams: Double,
        fatGrams: Double,
        targetCalories: Int,
        currentCalories: Int
    ) {
        self.proteinGrams = proteinGrams
        self.carbsGrams = carbsGrams
        self.fatGrams = fatGrams
        self.targetCalories = targetCalories
        self.currentCalories = currentCalories
    }
    
    public var body: some View {
        ZStack {
            // Ceramic Plate Rim
            Circle()
                .fill(Color(white: 0.11))
                .frame(width: 170, height: 170)
                .overlay(
                    Circle()
                        .stroke(
                            LinearGradient(
                                colors: [Color.white.opacity(0.35), SectionTheme.nutrition.accentColor.opacity(0.3)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 3
                        )
                )
                .shadow(color: SectionTheme.nutrition.accentColor.opacity(0.2), radius: 14, x: 0, y: 6)
            
            // Food Macro Segments inside Plate
            ZStack {
                // Protein Arc (Red)
                Circle()
                    .trim(from: 0.0, to: animatePlate ? 0.32 : 0.0)
                    .stroke(Color.red, style: StrokeStyle(lineWidth: 18, lineCap: .round))
                    .frame(width: 120, height: 120)
                    .rotationEffect(.degrees(0))
                
                // Carbs Arc (Amber)
                Circle()
                    .trim(from: 0.0, to: animatePlate ? 0.38 : 0.0)
                    .stroke(Color.orange, style: StrokeStyle(lineWidth: 18, lineCap: .round))
                    .frame(width: 120, height: 120)
                    .rotationEffect(.degrees(120))
                
                // Fats Arc (Lime)
                Circle()
                    .trim(from: 0.0, to: animatePlate ? 0.22 : 0.0)
                    .stroke(SectionTheme.nutrition.accentColor, style: StrokeStyle(lineWidth: 18, lineCap: .round))
                    .frame(width: 120, height: 120)
                    .rotationEffect(.degrees(260))
            }
            
            // Center Calorie Readout
            VStack(spacing: 0) {
                Text("\(currentCalories)")
                    .font(.heroNumber(28))
                    .foregroundStyle(.white)
                    .contentTransition(.numericText())
                Text("KCAL")
                    .font(.system(size: 9, weight: .black, design: .rounded))
                    .tracking(1.5)
                    .foregroundStyle(Color.white.opacity(0.7))
            }
        }
        .onAppear {
            withAnimation(.spring(response: 0.8, dampingFraction: 0.7)) {
                animatePlate = true
            }
        }
    }
}

// MARK: - Macro Pouring Stacked Bars
public struct MacroPouringBarsView: View {
    public var protein: Double
    public var proteinTarget: Double
    public var carbs: Double
    public var carbsTarget: Double
    public var fat: Double
    public var fatTarget: Double
    
    public init(
        protein: Double,
        proteinTarget: Double,
        carbs: Double,
        carbsTarget: Double,
        fat: Double,
        fatTarget: Double
    ) {
        self.protein = protein
        self.proteinTarget = max(1, proteinTarget)
        self.carbs = carbs
        self.carbsTarget = max(1, carbsTarget)
        self.fat = fat
        self.fatTarget = max(1, fatTarget)
    }
    
    public var body: some View {
        VStack(spacing: Spacing.sm) {
            pouringRow(title: "Protein", current: protein, target: proteinTarget, color: .red)
            pouringRow(title: "Carbohydrates", current: carbs, target: carbsTarget, color: .orange)
            pouringRow(title: "Fats", current: fat, target: fatTarget, color: SectionTheme.nutrition.accentColor)
        }
    }
    
    private func pouringRow(title: String, current: Double, target: Double, color: Color) -> some View {
        let progress = min(1.0, current / target)
        
        return VStack(spacing: 4) {
            HStack {
                Text(title)
                    .font(.system(size: 13, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                Spacer()
                Text("\(Int(current)) / \(Int(target)) g")
                    .font(.system(size: 12, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.6))
                    .contentTransition(.numericText())
            }
            
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.08))
                    
                    Capsule()
                        .fill(
                            LinearGradient(
                                colors: [color.opacity(0.7), color],
                                startPoint: .leading,
                                endPoint: .trailing
                            )
                        )
                        .frame(width: max(6, geo.size.width * CGFloat(progress)))
                        .shadow(color: color.opacity(0.4), radius: 6, x: 0, y: 2)
                }
            }
            .frame(height: 8)
            .animation(.spring(response: 0.6, dampingFraction: 0.75), value: current)
        }
    }
}

