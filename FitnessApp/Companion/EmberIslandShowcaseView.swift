import SwiftUI

public struct EmberIslandShowcaseView: View {
    @Environment(\.dismiss) private var dismiss
    
    public init() {}
    
    public var body: some View {
        NavigationStack {
            ZStack {
                Color(hex: "#06070B").ignoresSafeArea()
                
                ScrollViewReader { proxy in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 22) {
                        // Header matching spec image
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Ember Island")
                                .font(.system(size: 28, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                            Text("Every Dynamic Island and Live Activity state. Black pill, one accent per state, Ember as the constant.")
                                .font(.system(size: 13, design: .rounded))
                                .foregroundStyle(Color.white.opacity(0.65))
                        }
                        .padding(.top, 10)
                        
                        // 1. Water Reminder
                        showcaseCard(title: "1 • WATER REMINDER (stays until you tap)") {
                            VStack(spacing: 8) {
                                HStack(alignment: .top) {
                                    EmberDropletShowcaseAvatar(size: 34)
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 1) {
                                        Text("0 ml")
                                            .font(.system(size: 18, weight: .black, design: .rounded).monospacedDigit())
                                            .foregroundStyle(Color.cyan)
                                        Text("of 3,000 ml • 0%")
                                            .font(.system(size: 9, weight: .medium, design: .rounded).monospacedDigit())
                                            .foregroundStyle(.white.opacity(0.65))
                                    }
                                }
                                
                                VStack(alignment: .leading, spacing: 5) {
                                    Text("Give Ember a sip to keep glowing!")
                                        .font(.system(size: 12, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                    
                                    Capsule()
                                        .fill(Color.white.opacity(0.15))
                                        .frame(height: 4.5)
                                    
                                    HStack(spacing: 6) {
                                        Text("+250 ml")
                                            .font(.system(size: 11, weight: .bold, design: .rounded))
                                            .foregroundStyle(.black)
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 28)
                                            .background(Color.cyan, in: Capsule())
                                        Text("+500 ml")
                                            .font(.system(size: 11, weight: .bold, design: .rounded))
                                            .foregroundStyle(.white)
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 28)
                                            .background(Color(red: 0.12, green: 0.42, blue: 0.95), in: Capsule())
                                        Text("Snooze 15m")
                                            .font(.system(size: 11, weight: .bold, design: .rounded))
                                            .foregroundStyle(.white)
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 28)
                                            .background(Color.white.opacity(0.15), in: Capsule())
                                    }
                                }
                            }
                        }
                        
                        // 2. Water Logged
                        showcaseCard(title: "2 • WATER LOGGED (animated +250 ml, then ends)") {
                            VStack(spacing: 8) {
                                HStack(alignment: .top) {
                                    ZStack(alignment: .bottomTrailing) {
                                        EmberDropletShowcaseAvatar(size: 34)
                                        ZStack {
                                            Circle().fill(Color(red: 0.13, green: 0.77, blue: 0.37)).frame(width: 15, height: 15)
                                            Image(systemName: "checkmark").font(.system(size: 8, weight: .black)).foregroundStyle(.black)
                                        }
                                        .offset(x: 3, y: 3)
                                    }
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 1) {
                                        HStack(spacing: 4) {
                                            Text("+250")
                                                .font(.system(size: 11, weight: .black, design: .rounded).monospacedDigit())
                                                .foregroundStyle(.black)
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color(red: 0.13, green: 0.77, blue: 0.37), in: Capsule())
                                            Text("250 ml")
                                                .font(.system(size: 18, weight: .black, design: .rounded).monospacedDigit())
                                                .foregroundStyle(Color(red: 0.13, green: 0.77, blue: 0.37))
                                        }
                                        Text("of 3,000 ml • 8%")
                                            .font(.system(size: 9, weight: .medium, design: .rounded).monospacedDigit())
                                            .foregroundStyle(.white.opacity(0.65))
                                    }
                                }
                                
                                VStack(alignment: .leading, spacing: 5) {
                                    Text("✓ +250 ml added • Ember is glowing brighter")
                                        .font(.system(size: 12, weight: .bold, design: .rounded))
                                        .foregroundStyle(Color(red: 0.13, green: 0.77, blue: 0.37))
                                    
                                    GeometryReader { geo in
                                        ZStack(alignment: .leading) {
                                            Capsule().fill(Color.white.opacity(0.15))
                                            Capsule()
                                                .fill(LinearGradient(colors: [Color(red: 0.13, green: 0.77, blue: 0.37), Color.cyan], startPoint: .leading, endPoint: .trailing))
                                                .frame(width: max(8, geo.size.width * 0.083))
                                        }
                                    }
                                    .frame(height: 4.5)
                                }
                            }
                        }
                        
                        // 4. Workout, Lifting
                        showcaseCard(title: "4 • WORKOUT, LIFTING (Ember pose changes)") {
                            VStack(spacing: 8) {
                                HStack(alignment: .top) {
                                    EmberFlameShowcaseAvatar(pose: "lifting", size: 34)
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 0) {
                                        Text("Set")
                                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                                            .foregroundStyle(.white.opacity(0.6))
                                        HStack(spacing: 2) {
                                            Text("3")
                                                .font(.system(size: 15, weight: .black, design: .rounded))
                                                .foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.15))
                                            Text("/ 5")
                                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                                .foregroundStyle(.white.opacity(0.6))
                                        }
                                    }
                                }
                                
                                VStack(alignment: .leading, spacing: 5) {
                                    HStack {
                                        Text("Barbell Bench Press")
                                            .font(.system(size: 13, weight: .bold, design: .rounded))
                                            .foregroundStyle(.white)
                                        Spacer()
                                        HStack(spacing: 3) {
                                            ForEach(1...5, id: \.self) { i in
                                                Capsule()
                                                    .fill(i <= 3 ? Color(red: 1.0, green: 0.45, blue: 0.15) : Color.white.opacity(0.2))
                                                    .frame(width: 12, height: 3.5)
                                            }
                                        }
                                    }
                                    
                                    HStack(spacing: 6) {
                                        Text("Rest")
                                            .font(.system(size: 10, weight: .medium, design: .rounded))
                                            .foregroundStyle(.white.opacity(0.6))
                                        Capsule()
                                            .fill(LinearGradient(colors: [Color.red, Color(red: 1.0, green: 0.45, blue: 0.15)], startPoint: .leading, endPoint: .trailing))
                                            .frame(height: 3.5)
                                        Text("0:42")
                                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                                            .foregroundStyle(.white)
                                    }
                                    
                                    HStack(spacing: 6) {
                                        Text("Complete Set")
                                            .font(.system(size: 11, weight: .black, design: .rounded))
                                            .foregroundStyle(.black)
                                            .frame(maxWidth: .infinity)
                                            .frame(height: 28)
                                            .background(Color(red: 1.0, green: 0.45, blue: 0.15), in: Capsule())
                                        Text("Skip Rest")
                                            .font(.system(size: 11, weight: .bold, design: .rounded))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 10)
                                            .frame(height: 28)
                                            .background(Color.white.opacity(0.15), in: Capsule())
                                        Text("End")
                                            .font(.system(size: 11, weight: .bold, design: .rounded))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 12)
                                            .frame(height: 28)
                                            .background(Color(red: 0.45, green: 0.1, blue: 0.15), in: Capsule())
                                    }
                                }
                            }
                        }
                        
                        // 5. Workout, Resting
                        showcaseCard(title: "5 • WORKOUT, RESTING (dim, breathing)") {
                            VStack(spacing: 6) {
                                HStack(alignment: .top) {
                                    EmberFlameShowcaseAvatar(pose: "resting", size: 34)
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 0) {
                                        Text("Next")
                                            .font(.system(size: 9, weight: .semibold, design: .rounded))
                                            .foregroundStyle(.white.opacity(0.6))
                                        Text("80 kg × 6")
                                            .font(.system(size: 12, weight: .bold, design: .rounded))
                                            .foregroundStyle(.white)
                                    }
                                }
                                
                                VStack(spacing: 3) {
                                    Text("Resting • set 3 done")
                                        .font(.system(size: 11, weight: .medium, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.7))
                                    Text("1:12")
                                        .font(.system(size: 30, weight: .black, design: .monospaced))
                                        .foregroundStyle(.white)
                                    Capsule()
                                        .fill(Color.orange)
                                        .frame(height: 3)
                                        .padding(.horizontal, 16)
                                }
                            }
                        }
                        
                        // 6. New Personal Record
                        showcaseCard(title: "6 • NEW PERSONAL RECORD (auto-ends in 12 s)") {
                            VStack(spacing: 4) {
                                HStack(alignment: .top) {
                                    EmberFlameShowcaseAvatar(pose: "celebrate", size: 34)
                                    Spacer()
                                    Text("+5 kg")
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .foregroundStyle(.black)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color(red: 1.0, green: 0.78, blue: 0.2), in: Capsule())
                                }
                                
                                VStack(spacing: 2) {
                                    Text("NEW PR")
                                        .font(.system(size: 9, weight: .black, design: .rounded))
                                        .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.2))
                                        .tracking(1)
                                    Text("80 kg × 6")
                                        .font(.system(size: 24, weight: .black, design: .rounded))
                                        .foregroundStyle(.white)
                                    Text("Bench Press")
                                        .font(.system(size: 11, weight: .medium, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.6))
                                }
                            }
                        }
                        
                        // 9. Workout Complete
                        showcaseCard(title: "9 • WORKOUT COMPLETE (3 s, then ends)") {
                            VStack(spacing: 8) {
                                HStack(alignment: .top) {
                                    EmberFlameShowcaseAvatar(pose: "celebrate", size: 34)
                                    Spacer()
                                    Text("+86 XP")
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(Color(red: 0.38, green: 0.15, blue: 0.72), in: Capsule())
                                }
                                
                                VStack(spacing: 5) {
                                    Text("Workout complete")
                                        .font(.system(size: 13, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                    
                                    HStack {
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text("48 min")
                                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                                .foregroundStyle(.white)
                                            Text("Time")
                                                .font(.system(size: 9, weight: .medium, design: .rounded))
                                                .foregroundStyle(.white.opacity(0.5))
                                        }
                                        Spacer()
                                        VStack(spacing: 1) {
                                            Text("14")
                                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                                .foregroundStyle(.white)
                                            Text("Sets")
                                                .font(.system(size: 9, weight: .medium, design: .rounded))
                                                .foregroundStyle(.white.opacity(0.5))
                                        }
                                        Spacer()
                                        VStack(alignment: .trailing, spacing: 1) {
                                            Text("9,420 kg")
                                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                                .foregroundStyle(.white)
                                            Text("Volume")
                                                .font(.system(size: 9, weight: .medium, design: .rounded))
                                                .foregroundStyle(.white.opacity(0.5))
                                        }
                                    }
                                    .padding(.horizontal, 4)
                                    
                                    Capsule()
                                        .fill(LinearGradient(colors: [Color.red, Color.orange], startPoint: .leading, endPoint: .trailing))
                                        .frame(height: 3)
                                }
                            }
                        }
                        
                        // Compact and Minimal
                        VStack(alignment: .leading, spacing: 8) {
                            Text("COMPACT AND MINIMAL")
                                .font(.system(size: 10, weight: .black, design: .monospaced))
                                .foregroundStyle(.white.opacity(0.6))
                            
                            HStack(spacing: 12) {
                                HStack(spacing: 6) {
                                    Image(systemName: "drop.fill").font(.system(size: 11, weight: .bold)).foregroundStyle(Color.cyan)
                                    Text("250 ml").font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit()).foregroundStyle(Color.cyan)
                                }
                                .padding(.horizontal, 10).padding(.vertical, 6)
                                .background(Color.black, in: Capsule())
                                .overlay(Capsule().stroke(Color.white.opacity(0.12), lineWidth: 1))
                                
                                HStack(spacing: 6) {
                                    Image(systemName: "flame.fill").font(.system(size: 11, weight: .bold)).foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.15))
                                    Text("24:18").font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundStyle(.white)
                                }
                                .padding(.horizontal, 10).padding(.vertical, 6)
                                .background(Color.black, in: Capsule())
                                .overlay(Capsule().stroke(Color.white.opacity(0.12), lineWidth: 1))
                                
                                Image(systemName: "flame.fill").font(.system(size: 12, weight: .bold)).foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.15))
                                    .padding(8)
                                    .background(Color.black, in: Circle())
                                    .overlay(Circle().stroke(Color.white.opacity(0.12), lineWidth: 1))
                            }
                        }
                        .padding(.top, 4)
                        .padding(.bottom, 30)
                        .id("showcaseBottom")
                    }
                    .padding(.horizontal, 16)
                }
                .onAppear {
                    if ProcessInfo.processInfo.arguments.contains("-showcaseBottom") {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            withAnimation {
                                proxy.scrollTo("showcaseBottom", anchor: .bottom)
                            }
                        }
                    }
                }
                }
            }
            .navigationTitle("Ember Island")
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
    
    private func showcaseCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.white.opacity(0.7))
            
            VStack {
                content()
            }
            .padding(14)
            .background(Color.black, in: RoundedRectangle(cornerRadius: 32))
            .overlay(
                RoundedRectangle(cornerRadius: 32)
                    .stroke(Color.white.opacity(0.14), lineWidth: 1)
            )
        }
    }
}

private struct EmberDropletShowcaseAvatar: View {
    var size: CGFloat = 34
    
    var body: some View {
        ZStack {
            Image(systemName: "drop.fill")
                .font(.system(size: size * 0.85, weight: .bold))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color(red: 0.75, green: 0.98, blue: 1.0), Color.cyan, Color(red: 0.08, green: 0.4, blue: 0.9)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            HStack(spacing: size * 0.14) {
                Circle().fill(Color(red: 0.02, green: 0.12, blue: 0.28)).frame(width: size * 0.11, height: size * 0.14)
                Circle().fill(Color(red: 0.02, green: 0.12, blue: 0.28)).frame(width: size * 0.11, height: size * 0.14)
            }
            .offset(y: size * 0.08)
        }
        .frame(width: size, height: size)
    }
}

private struct EmberFlameShowcaseAvatar: View {
    var pose: String
    var size: CGFloat = 34
    
    var body: some View {
        ZStack {
            Image(systemName: "flame.fill")
                .font(.system(size: size * 0.85, weight: .bold))
                .foregroundStyle(
                    LinearGradient(
                        colors: [Color(red: 1.0, green: 0.95, blue: 0.6), flameColor, Color(red: 0.85, green: 0.1, blue: 0.35)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            HStack(spacing: size * 0.14) {
                if pose == "celebrate" {
                    Image(systemName: "sparkle").font(.system(size: size * 0.22, weight: .bold)).foregroundStyle(.white)
                    Image(systemName: "sparkle").font(.system(size: size * 0.22, weight: .bold)).foregroundStyle(.white)
                } else if pose == "resting" {
                    Capsule().fill(.white).frame(width: size * 0.12, height: size * 0.05)
                    Capsule().fill(.white).frame(width: size * 0.12, height: size * 0.05)
                } else {
                    Circle().fill(.white).frame(width: size * 0.11, height: size * 0.14)
                    Circle().fill(.white).frame(width: size * 0.11, height: size * 0.14)
                }
            }
            .offset(y: size * 0.08)
        }
        .frame(width: size, height: size)
    }
    
    private var flameColor: Color {
        switch pose {
        case "resting": return Color.cyan
        case "celebrate": return Color.yellow
        default: return Color(red: 1.0, green: 0.35, blue: 0.1)
        }
    }
}
