import SwiftUI

public struct VoiceHelpSheet: View {
    @Environment(\.dismiss) private var dismiss
    
    public init() {}
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: "#06070B").ignoresSafeArea()
                
                ScrollView {
                    VStack(alignment: .leading, spacing: Spacing.lg) {
                        // Header
                        VStack(alignment: .leading, spacing: 6) {
                            Text("What Can I Say?")
                                .font(.system(size: 26, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                            Text("Just talk naturally to Ember. Words, numbers, and workout shorthand all work.")
                                .font(.system(size: 14, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.7))
                        }
                        .padding(.top, 4)
                        
                        // Workout Section
                        exampleGroup(
                            title: "Workout Sets & Actions",
                            icon: "flame.fill",
                            color: SectionTheme.workouts.accentColor,
                            examples: [
                                "\"Bench press, 60 kilos, 8 reps\"",
                                "\"Squats 100 kg for 5 reps\"",
                                "\"Incline dumbbell 24 kg 10\"",
                                "\"Same again\" (repeats your last set)",
                                "\"Start workout\"",
                                "\"End workout\"",
                                "\"Skip rest\""
                            ]
                        )
                        
                        // Hydration Section
                        exampleGroup(
                            title: "Water & Hydration",
                            icon: "drop.fill",
                            color: SectionTheme.hydration.accentColor,
                            examples: [
                                "\"Drank 500 ml of water\"",
                                "\"Had a glass of water\"",
                                "\"1 liter water\"",
                                "\"Log 250 ml water\""
                            ]
                        )
                        
                        // Food & Nutrition Section
                        exampleGroup(
                            title: "Meals & Fuel",
                            icon: "leaf.fill",
                            color: SectionTheme.nutrition.accentColor,
                            examples: [
                                "\"Had two eggs and toast\"",
                                "\"Drank a protein shake\"",
                                "\"Chicken and rice bowl\"",
                                "\"Oatmeal with banana\"",
                                "\"Salmon and rice\""
                            ]
                        )
                        
                        // Corrections & Undo
                        exampleGroup(
                            title: "Corrections & Undo",
                            icon: "arrow.uturn.backward",
                            color: Color.orange,
                            examples: [
                                "\"Undo\"",
                                "\"Cancel that\"",
                                "\"Revert last action\""
                            ]
                        )
                        
                        // Privacy Guarantee Callout
                        HStack(spacing: 12) {
                            Image(systemName: "lock.shield.fill")
                                .font(.system(size: 22))
                                .foregroundStyle(Color.green)
                            VStack(alignment: .leading, spacing: 2) {
                                Text("100% On-Device & Private")
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                Text("No audio recordings are ever stored or sent over the internet.")
                                    .font(.system(size: 11, design: .rounded))
                                    .foregroundStyle(Color.white.opacity(0.6))
                            }
                        }
                        .padding(Spacing.md)
                        .layeredGlass(accent: Color.green, cornerRadius: CornerRadius.md)
                    }
                    .padding(Spacing.md)
                }
            }
            .navigationTitle("Voice Guide")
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
    
    private func exampleGroup(title: String, icon: String, color: Color, examples: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .foregroundStyle(color)
                    .font(.system(size: 14, weight: .bold))
                Text(title)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
            }
            
            VStack(alignment: .leading, spacing: 6) {
                ForEach(examples, id: \.self) { ex in
                    HStack(alignment: .top, spacing: 8) {
                        Text("•")
                            .foregroundStyle(color)
                            .font(.system(size: 14, weight: .bold))
                        Text(ex)
                            .font(.system(size: 13, weight: .medium, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.85))
                    }
                }
            }
            .padding(.leading, 6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Spacing.md)
        .layeredGlass(accent: color, cornerRadius: CornerRadius.md)
    }
}
