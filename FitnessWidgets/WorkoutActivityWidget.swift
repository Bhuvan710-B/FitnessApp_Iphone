import SwiftUI
import WidgetKit
import ActivityKit

// MARK: - Ember Workout Flame Spirit View for WidgetKit
struct EmberWorkoutFlameView: View {
    var pose: String
    var size: CGFloat = 34
    
    var body: some View {
        ZStack {
            // Ambient Aura
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            emberColor.opacity(0.4),
                            Color(red: 0.9, green: 0.1, blue: 0.3).opacity(0.15),
                            Color.clear
                        ],
                        center: .center,
                        startRadius: 2,
                        endRadius: size / 1.4
                    )
                )
                .frame(width: size * 1.3, height: size * 1.3)
                .blur(radius: 4)
            
            // Outer Flame Layer
            Image(systemName: "flame.fill")
                .font(.system(size: size * 0.85, weight: .bold))
                .foregroundStyle(
                    LinearGradient(
                        colors: [
                            Color(red: 1.0, green: 0.95, blue: 0.6),
                            emberColor,
                            Color(red: 0.85, green: 0.1, blue: 0.35)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: emberColor.opacity(0.8), radius: 6)
                .symbolEffect(.bounce, value: pose == "celebrate")
            
            // Cute Glowing Eyes
            HStack(spacing: size * 0.14) {
                if pose == "celebrate" {
                    Image(systemName: "sparkle")
                        .font(.system(size: size * 0.22, weight: .bold))
                        .foregroundStyle(Color.white)
                    Image(systemName: "sparkle")
                        .font(.system(size: size * 0.22, weight: .bold))
                        .foregroundStyle(Color.white)
                } else if pose == "resting" {
                    Capsule()
                        .fill(Color.white)
                        .frame(width: size * 0.12, height: size * 0.05)
                    Capsule()
                        .fill(Color.white)
                        .frame(width: size * 0.12, height: size * 0.05)
                } else {
                    Circle()
                        .fill(Color.white)
                        .frame(width: size * 0.11, height: size * 0.14)
                    Circle()
                        .fill(Color.white)
                        .frame(width: size * 0.11, height: size * 0.14)
                }
            }
            .offset(y: size * 0.08)
        }
        .frame(width: size, height: size)
    }
    
    private var emberColor: Color {
        switch pose {
        case "lifting": return Color(red: 1.0, green: 0.35, blue: 0.1)
        case "resting": return Color.cyan
        case "celebrate": return Color.yellow
        default: return Color(red: 1.0, green: 0.1, blue: 0.5)
        }
    }
}

public struct WorkoutActivityWidget: Widget {
    public init() {}
    
    public var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutActivityAttributes.self) { context in
            // Lock Screen Presentation
            HStack(spacing: 14) {
                // Ember Pose Avatar
                ZStack {
                    Circle()
                        .fill(emberPoseColor(context.state.pose).opacity(0.2))
                        .frame(width: 48, height: 48)
                    
                    EmberWorkoutFlameView(pose: context.state.pose, size: 38)
                }
                
                VStack(alignment: .leading, spacing: 3) {
                    if context.state.isEndingSummary {
                        HStack(spacing: 6) {
                            Text("🎉 WORKOUT COMPLETE")
                                .font(.headline.bold())
                                .foregroundStyle(Color(red: 0.45, green: 0.95, blue: 0.20))
                            Text("+\(context.state.summaryXpEarned) XP")
                                .font(.caption.bold())
                                .foregroundStyle(Color.yellow)
                        }
                        ProgressView(value: context.state.evolutionProgress)
                            .tint(Color.yellow)
                    } else if let reminder = context.state.temporaryReminderMessage {
                        Text("💧 HYDRATION NUDGE")
                            .font(.caption2.bold())
                            .foregroundStyle(Color.cyan)
                        Text(reminder)
                            .font(.subheadline.bold())
                            .foregroundStyle(.white)
                    } else {
                        Text(context.state.exerciseName)
                            .font(.headline.bold())
                            .foregroundStyle(.white)
                        
                        if context.state.isResting, let restEnd = context.state.restEndDate {
                            HStack(spacing: 4) {
                                Text("Rest:")
                                    .font(.caption.bold())
                                    .foregroundStyle(Color.orange)
                                Text(timerInterval: Date()...restEnd, countsDown: true)
                                    .font(.caption.bold().monospacedDigit())
                                    .foregroundStyle(Color.orange)
                            }
                        } else {
                            Text("Set \(context.state.currentSet) of \(context.state.totalSets) • \(Int(context.state.weightKg))kg × \(context.state.reps)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                
                Spacer()
                
                if !context.state.isEndingSummary {
                    Button(intent: CompleteSetIntent()) {
                        Text("Next")
                            .font(.caption.bold())
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                    }
                    .tint(emberPoseColor(context.state.pose))
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding(16)
            .activityBackgroundTint(Color.black.opacity(0.88))
        } dynamicIsland: { context in
            DynamicIsland {
                // Expanded Leading: Ember Avatar
                DynamicIslandExpandedRegion(.leading) {
                    EmberWorkoutFlameView(pose: context.state.isResting ? "resting" : context.state.pose, size: 34)
                        .padding(.leading, 4)
                        .padding(.top, 2)
                }
                
                // Expanded Trailing: Stat badge (Matches spec)
                DynamicIslandExpandedRegion(.trailing) {
                    if context.state.isQuickLog {
                        Link(destination: URL(string: "titanfitness://quickLog")!) {
                            HStack(spacing: 4) {
                                Text("Resume")
                                    .font(.system(size: 11, weight: .bold, design: .rounded))
                                Image(systemName: "arrow.up.forward.app")
                                    .font(.system(size: 10, weight: .bold))
                            }
                            .foregroundStyle(.black)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color(red: 1.0, green: 0.45, blue: 0.15), in: Capsule())
                        }
                        .padding(.trailing, 4)
                        .padding(.top, 2)
                    } else if context.state.isEndingSummary {
                        // State 9: +86 XP purple badge
                        Text("+\(context.state.summaryXpEarned > 0 ? context.state.summaryXpEarned : 86) XP")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color(red: 0.38, green: 0.15, blue: 0.72), in: Capsule())
                            .padding(.trailing, 4)
                            .padding(.top, 2)
                    } else if context.state.isPR {
                        // State 6: +5 kg gold badge
                        Text("+\(Int(context.state.prDeltaKg)) kg")
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundStyle(.black)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color(red: 1.0, green: 0.78, blue: 0.2), in: Capsule())
                            .padding(.trailing, 4)
                            .padding(.top, 2)
                    } else if context.state.isResting {
                        // State 5: Next exercise stat
                        VStack(alignment: .trailing, spacing: 1) {
                            Text("Next")
                                .font(.system(size: 9, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.6))
                            Text("\(Int(context.state.weightKg)) kg × \(context.state.reps)")
                                .font(.system(size: 12, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                        }
                        .padding(.trailing, 4)
                        .padding(.top, 2)
                    } else {
                        // State 4: Set X / Y
                        VStack(alignment: .trailing, spacing: 0) {
                            Text("Set")
                                .font(.system(size: 9, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.6))
                            HStack(spacing: 2) {
                                Text("\(context.state.currentSet)")
                                    .font(.system(size: 15, weight: .black, design: .rounded))
                                    .foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.15))
                                Text("/ \(context.state.totalSets)")
                                    .font(.system(size: 12, weight: .bold, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.6))
                            }
                        }
                        .padding(.trailing, 4)
                        .padding(.top, 2)
                    }
                }
                
                // Expanded Bottom: Main Content (Disciplined height prevents clipping)
                DynamicIslandExpandedRegion(.bottom) {
                    if context.state.isQuickLog {
                        // Quick Log in progress state
                        VStack(alignment: .leading, spacing: 4) {
                            Text(context.state.exerciseName)
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                            Text("Logging workout in progress • Tap to finish recording sets")
                                .font(.system(size: 11, design: .rounded))
                                .foregroundStyle(.white.opacity(0.7))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 4)
                        .padding(.bottom, 6)
                    } else if context.state.isEndingSummary {
                        // State 9: WORKOUT COMPLETE (3 s, then ends)
                        VStack(spacing: 5) {
                            Text("Workout complete")
                                .font(.system(size: 13, weight: .bold, design: .rounded))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            
                            HStack {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("\(max(1, context.state.totalDurationSeconds / 60)) min")
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                    Text("Time")
                                        .font(.system(size: 9, weight: .medium, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.5))
                                }
                                Spacer()
                                VStack(spacing: 1) {
                                    Text("\(context.state.totalSets)")
                                        .font(.system(size: 14, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                    Text("Sets")
                                        .font(.system(size: 9, weight: .medium, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.5))
                                }
                                Spacer()
                                VStack(alignment: .trailing, spacing: 1) {
                                    let vol = context.state.totalVolumeKg > 0 ? context.state.totalVolumeKg : (context.state.weightKg * Double(context.state.reps * context.state.totalSets))
                                    Text("\(Int(vol).formatted()) kg")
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
                        .padding(.horizontal, 4)
                        .padding(.bottom, 6)
                    } else if context.state.isPR {
                        // State 6: NEW PERSONAL RECORD
                        VStack(spacing: 2) {
                            Text("NEW PR")
                                .font(.system(size: 9, weight: .black, design: .rounded))
                                .foregroundStyle(Color(red: 1.0, green: 0.78, blue: 0.2))
                                .tracking(1)
                            Text("\(Int(context.state.weightKg)) kg × \(context.state.reps)")
                                .font(.system(size: 24, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                            Text(context.state.exerciseName)
                                .font(.system(size: 11, weight: .medium, design: .rounded))
                                .foregroundStyle(.white.opacity(0.6))
                        }
                        .padding(.bottom, 6)
                    } else if context.state.isResting {
                        // State 5: WORKOUT, RESTING - Disciplined 2-row layout prevents any clipping
                        VStack(spacing: 4) {
                            HStack(alignment: .center) {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text("Resting • set \(context.state.currentSet) done")
                                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.65))
                                    if let restEnd = context.state.restEndDate {
                                        Text(timerInterval: Date()...restEnd, countsDown: true)
                                            .font(.system(size: 18, weight: .black, design: .rounded))
                                            .foregroundStyle(Color.orange)
                                            .contentTransition(.numericText())
                                    }
                                }
                                
                                Spacer()
                                
                                HStack(spacing: 6) {
                                    Button(intent: SkipRestIntent()) {
                                        Text("Skip Rest")
                                            .font(.system(size: 11, weight: .bold, design: .rounded))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 10)
                                            .frame(height: 24)
                                            .background(Color.white.opacity(0.18), in: Capsule())
                                    }
                                    .buttonStyle(.plain)
                                    
                                    Button(intent: EndWorkoutLiveIntent()) {
                                        Text("End")
                                            .font(.system(size: 11, weight: .bold, design: .rounded))
                                            .foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.45))
                                            .padding(.horizontal, 10)
                                            .frame(height: 24)
                                            .background(Color(red: 0.45, green: 0.1, blue: 0.15), in: Capsule())
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            
                            if let restEnd = context.state.restEndDate {
                                ProgressView(timerInterval: Date()...restEnd, countsDown: true)
                                    .labelsHidden()
                                    .tint(Color.orange)
                                    .frame(height: 2.5)
                            }
                        }
                        .padding(.horizontal, 4)
                        .padding(.bottom, 2)
                    } else {
                        // State 4: WORKOUT, LIFTING - Compact & thumb-friendly without clipping
                        VStack(spacing: 4) {
                            HStack(alignment: .center, spacing: 6) {
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(context.state.exerciseName)
                                        .font(.system(size: 12, weight: .bold, design: .rounded))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                    Text("\(Int(context.state.weightKg)) kg × \(context.state.reps) reps")
                                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                                        .foregroundStyle(.white.opacity(0.65))
                                }
                                
                                Spacer()
                                
                                // Segmented set dashes
                                HStack(spacing: 3) {
                                    ForEach(1...max(1, context.state.totalSets), id: \.self) { i in
                                        Capsule()
                                            .fill(i <= context.state.currentSet ? Color(red: 1.0, green: 0.45, blue: 0.15) : Color.white.opacity(0.2))
                                            .frame(width: 10, height: 3)
                                    }
                                }
                            }
                            
                            HStack(spacing: 6) {
                                Button(intent: CompleteSetIntent()) {
                                    HStack(spacing: 4) {
                                        Image(systemName: "checkmark")
                                            .font(.system(size: 10, weight: .black))
                                        Text("Complete Set \(context.state.currentSet)")
                                            .font(.system(size: 11, weight: .black, design: .rounded))
                                    }
                                    .foregroundStyle(.black)
                                    .frame(maxWidth: .infinity)
                                    .frame(height: 24)
                                    .background(Color(red: 1.0, green: 0.45, blue: 0.15), in: Capsule())
                                }
                                .buttonStyle(.plain)
                                
                                Button(intent: EndWorkoutLiveIntent()) {
                                    Text("End")
                                        .font(.system(size: 11, weight: .bold, design: .rounded))
                                        .foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.45))
                                        .padding(.horizontal, 10)
                                        .frame(height: 24)
                                        .background(Color(red: 0.45, green: 0.1, blue: 0.15), in: Capsule())
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.horizontal, 4)
                        .padding(.bottom, 2)
                    }
                }
            } compactLeading: {
                // Compact Leading: ONLY the flame glyph, fixed ~22x22 pt, no Spacer or maxWidth: .infinity
                Image(systemName: "flame.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(context.state.isResting ? Color.orange.opacity(0.85) : Color(red: 1.0, green: 0.45, blue: 0.15))
                    .frame(width: 22, height: 22)
            } compactTrailing: {
                // Compact Trailing: ONLY fixed ~44 pt width (hugs cutout like hydration)
                if context.state.isQuickLog {
                    HStack(spacing: 2) {
                        Image(systemName: "pencil")
                            .font(.system(size: 10, weight: .bold))
                        Text("Log")
                            .font(.system(size: 12, weight: .bold, design: .rounded))
                    }
                    .foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.15))
                    .frame(width: 44, alignment: .trailing)
                } else if context.state.isResting, let restEnd = context.state.restEndDate {
                    Text(timerInterval: Date()...restEnd, countsDown: true)
                        .font(.system(size: 13, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(Color.orange)
                        .lineLimit(1)
                        .multilineTextAlignment(.trailing)
                        .minimumScaleFactor(0.8)
                        .frame(width: 44, alignment: .trailing)
                } else {
                    let endLimit = context.state.workoutStartDate.addingTimeInterval(3600 * 12)
                    Text(timerInterval: context.state.workoutStartDate...endLimit, countsDown: false)
                        .font(.system(size: 13, weight: .bold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .multilineTextAlignment(.trailing)
                        .minimumScaleFactor(0.8)
                        .frame(width: 44, alignment: .trailing)
                }
            } minimal: {
                // Minimal: only the flame glyph, ~20x20 pt. Show rest vs lifting through glyph (dim breathing vs bright)
                Image(systemName: "flame.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(context.state.isResting ? Color.orange.opacity(0.55) : Color(red: 1.0, green: 0.45, blue: 0.15))
                    .symbolEffect(.pulse, options: .repeating, isActive: context.state.isResting)
                    .frame(width: 20, height: 20)
            }
        }
    }
    
    private func emberPoseColor(_ pose: String) -> Color {
        switch pose {
        case "lifting": return Color(red: 1.0, green: 0.45, blue: 0.15)
        case "resting": return Color.orange.opacity(0.8)
        case "celebrate": return Color.yellow
        default: return Color(red: 1.0, green: 0.45, blue: 0.15)
        }
    }
}
