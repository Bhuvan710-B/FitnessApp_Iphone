import SwiftUI
import WidgetKit
import ActivityKit

// MARK: - Ember Water Droplet Avatar for WidgetKit (Matches Design Spec)
struct EmberDropletFlameView: View {
    var size: CGFloat = 34
    
    var body: some View {
        ZStack {
            // Ambient Aura
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.cyan.opacity(0.45),
                            Color(red: 0.05, green: 0.35, blue: 0.9).opacity(0.15),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 2,
                        endRadius: size / 1.3
                    )
                )
                .frame(width: size * 1.3, height: size * 1.3)
                .blur(radius: 4)
            
            // Droplet Body
            Image(systemName: "drop.fill")
                .font(.system(size: size * 0.85, weight: .bold))
                .foregroundStyle(
                    LinearGradient(
                        colors: [
                            Color(red: 0.75, green: 0.98, blue: 1.0),
                            Color.cyan,
                            Color(red: 0.08, green: 0.4, blue: 0.9)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: Color.cyan.opacity(0.8), radius: 5)
            
            // Cute dark dot eyes (Ember Droplet)
            HStack(spacing: size * 0.14) {
                Circle()
                    .fill(Color(red: 0.02, green: 0.12, blue: 0.28))
                    .frame(width: size * 0.11, height: size * 0.14)
                Circle()
                    .fill(Color(red: 0.02, green: 0.12, blue: 0.28))
                    .frame(width: size * 0.11, height: size * 0.14)
            }
            .offset(y: size * 0.08)
        }
        .frame(width: size, height: size)
    }
}

public struct WaterActivityWidget: Widget {
    public init() {}
    
    public var body: some WidgetConfiguration {
        ActivityConfiguration(for: WaterActivityAttributes.self) { context in
            // Lock Screen Presentation: Black pill with cyan accent
            VStack(spacing: 10) {
                HStack(spacing: 12) {
                    ZStack(alignment: .bottomTrailing) {
                        EmberDropletFlameView(size: 36)
                        if context.state.isSuccess {
                            ZStack {
                                Circle()
                                    .fill(Color(red: 0.13, green: 0.77, blue: 0.37))
                                    .frame(width: 16, height: 16)
                                Image(systemName: "checkmark")
                                    .font(.system(size: 9, weight: .black))
                                    .foregroundStyle(.black)
                            }
                            .offset(x: 3, y: 3)
                            .transition(.scale.combined(with: .opacity))
                        }
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        let loggedDelta = context.state.amountLogged > 0 ? context.state.amountLogged : 250
                        if context.state.isSuccess {
                            Text("+\(loggedDelta) ml added!")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(Color(red: 0.13, green: 0.77, blue: 0.37))
                        } else if context.state.isSnoozed {
                            Text("Snoozed 15m ⏳")
                                .font(.system(size: 14, weight: .bold, design: .rounded))
                                .foregroundStyle(Color.orange)
                        } else {
                            Text("Give Ember a sip to keep glowing!")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                        }
                        
                        HStack(spacing: 4) {
                            Text("\(context.state.currentAmountMl.formatted())")
                                .font(.system(size: 12, weight: .black, design: .rounded).monospacedDigit())
                                .foregroundStyle(context.state.isSuccess ? Color(red: 0.13, green: 0.77, blue: 0.37) : Color.cyan)
                                .contentTransition(.numericText(value: Double(context.state.currentAmountMl)))
                                .animation(.spring(response: 0.45, dampingFraction: 0.8), value: context.state.currentAmountMl)
                            Text("/ \(context.state.targetAmountMl.formatted()) ml (\(Int(context.state.progress * 100))%)")
                                .font(.system(size: 11, weight: .medium, design: .rounded).monospacedDigit())
                                .foregroundStyle(.white.opacity(0.65))
                                .contentTransition(.numericText(value: Double(Int(context.state.progress * 100))))
                        }
                    }
                    
                    Spacer()
                    
                    if !context.state.isSnoozed {
                        HStack(spacing: 6) {
                            Button(intent: LogWaterIntent(amountMl: 250)) {
                                Text("+250 ml")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundStyle(.black)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color.cyan, in: Capsule())
                            }
                            
                            Button(intent: SnoozeWaterReminderIntent()) {
                                Text("Snooze")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color.white.opacity(0.15), in: Capsule())
                            }
                        }
                    }
                }
                
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.15))
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: context.state.isSuccess
                                        ? [Color(red: 0.13, green: 0.77, blue: 0.37), Color.cyan]
                                        : [Color.cyan, Color(red: 0.12, green: 0.42, blue: 0.95)],
                                    startPoint: .leading,
                                    endPoint: .trailing
                                )
                            )
                            .frame(width: context.state.currentAmountMl > 0 ? max(8, geo.size.width * CGFloat(context.state.progress)) : 0)
                    }
                }
                .frame(height: 4)
                .animation(.spring(response: 0.55, dampingFraction: 0.78), value: context.state.currentAmountMl)
            }
            .padding(14)
            .activityBackgroundTint(Color.black)
        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded Leading: Droplet Ember with optional green checkmark badge on water logged
                DynamicIslandExpandedRegion(.leading) {
                    ZStack(alignment: .bottomTrailing) {
                        EmberDropletFlameView(size: 34)
                        if context.state.isSuccess {
                            ZStack {
                                Circle()
                                    .fill(Color(red: 0.13, green: 0.77, blue: 0.37))
                                    .frame(width: 15, height: 15)
                                Image(systemName: "checkmark")
                                    .font(.system(size: 8, weight: .black))
                                    .foregroundStyle(.black)
                            }
                            .offset(x: 3, y: 3)
                            .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .padding(.leading, 4)
                    .padding(.top, 2)
                }
                
                // Expanded Trailing: Always shows current ml (starts at 0 ml and counts +250 in animation)
                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 1) {
                        HStack(spacing: 4) {
                            if context.state.isSuccess && context.state.amountLogged > 0 {
                                Text("+\(context.state.amountLogged)")
                                    .font(.system(size: 11, weight: .black, design: .rounded).monospacedDigit())
                                    .foregroundStyle(.black)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color(red: 0.13, green: 0.77, blue: 0.37), in: Capsule())
                                    .transition(.scale.combined(with: .opacity))
                            }
                            Text("\(context.state.currentAmountMl.formatted()) ml")
                                .font(.system(size: 18, weight: .black, design: .rounded).monospacedDigit())
                                .foregroundStyle(context.state.isSuccess ? Color(red: 0.13, green: 0.77, blue: 0.37) : Color.cyan)
                                .contentTransition(.numericText(value: Double(context.state.currentAmountMl)))
                                .animation(.spring(response: 0.45, dampingFraction: 0.8), value: context.state.currentAmountMl)
                        }
                        Text("of \(context.state.targetAmountMl.formatted()) ml • \(Int(context.state.progress * 100))%")
                            .font(.system(size: 9, weight: .medium, design: .rounded).monospacedDigit())
                            .foregroundStyle(.white.opacity(0.65))
                            .contentTransition(.numericText(value: Double(Int(context.state.progress * 100))))
                    }
                    .padding(.trailing, 4)
                    .padding(.top, 2)
                }
                
                // Expanded Bottom: Message, Continuous Animated Progress, and Buttons
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 5) {
                        let loggedDelta = context.state.amountLogged > 0 ? context.state.amountLogged : 250
                        Text(
                            context.state.isSuccess
                                ? "✓ +\(loggedDelta) ml added • Ember is glowing brighter"
                                : (context.state.isSnoozed ? "Snoozed 15m ⏳" : "Give Ember a sip to keep glowing!")
                        )
                        .font(.system(size: 12, weight: .bold, design: .rounded))
                        .foregroundStyle(context.state.isSuccess ? Color(red: 0.13, green: 0.77, blue: 0.37) : .white)
                        .lineLimit(1)
                        
                        // Unified fluid progress bar across normal & logged states for smooth width animation
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.white.opacity(0.15))
                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: context.state.isSuccess
                                                ? [Color(red: 0.13, green: 0.77, blue: 0.37), Color.cyan]
                                                : [Color.cyan, Color(red: 0.12, green: 0.42, blue: 0.95)],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: context.state.currentAmountMl > 0 ? max(8, geo.size.width * CGFloat(context.state.progress)) : 0)
                            }
                        }
                        .frame(height: 4.5)
                        .animation(.spring(response: 0.55, dampingFraction: 0.78), value: context.state.currentAmountMl)
                        
                        // 3 pill buttons: [+250 ml] [+500 ml] [Snooze 15m]
                        HStack(spacing: 6) {
                            Button(intent: LogWaterIntent(amountMl: 250)) {
                                Text("+250 ml")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundStyle(.black)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 28)
                                    .background(Color.cyan, in: Capsule())
                            }
                            
                            Button(intent: LogWaterIntent(amountMl: 500)) {
                                Text("+500 ml")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 28)
                                    .background(Color(red: 0.12, green: 0.42, blue: 0.95), in: Capsule())
                            }
                            
                            Button(intent: SnoozeWaterReminderIntent()) {
                                Text("Snooze 15m")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 28)
                                    .background(Color.white.opacity(0.15), in: Capsule())
                            }
                        }
                        .padding(.top, 2)
                    }
                    .padding(.horizontal, 4)
                    .padding(.bottom, 4)
                }
            } compactLeading: {
                // Compact Leading: ONLY Droplet or Checkmark glyph, fixed ~22x22 pt, no Spacer or maxWidth
                Image(systemName: context.state.isSuccess ? "checkmark.circle.fill" : "drop.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(context.state.isSuccess ? Color(red: 0.13, green: 0.77, blue: 0.37) : Color.cyan)
                    .frame(width: 22, height: 22)
            } compactTrailing: {
                // Compact Trailing: Short fixed-width text (~64 pt) showing live currentAmountMl (0 ml -> 250 ml animated)
                Text("\(context.state.currentAmountMl.formatted()) ml")
                    .font(.system(size: 13, weight: .semibold, design: .rounded).monospacedDigit())
                    .foregroundStyle(context.state.isSuccess ? Color(red: 0.13, green: 0.77, blue: 0.37) : Color.cyan)
                    .contentTransition(.numericText(value: Double(context.state.currentAmountMl)))
                    .animation(.spring(response: 0.45, dampingFraction: 0.8), value: context.state.currentAmountMl)
                    .lineLimit(1)
                    .multilineTextAlignment(.trailing)
                    .minimumScaleFactor(0.8)
                    .frame(width: 64, alignment: .trailing)
            } minimal: {
                // Minimal: ONLY Droplet or checkmark glyph, fixed ~20x20 pt
                Image(systemName: context.state.isSuccess ? "checkmark" : "drop.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(context.state.isSuccess ? Color(red: 0.13, green: 0.77, blue: 0.37) : Color.cyan)
                    .frame(width: 20, height: 20)
            }
        }
    }
}
