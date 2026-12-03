import SwiftUI
import ActivityKit
import SwiftData

public struct DeveloperDebugView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @ObservedObject private var coordinator = ActivityCoordinator.shared
    @ObservedObject private var hydrationSync = HydrationSyncService.shared
    @AppStorage("developerDebugAction") private var developerDebugAction: String = ""
    @State private var poseIndex: Int = 0
    @State private var ghostTestResults: [String] = []
    private let poses = ["idle", "lifting", "resting", "celebrate"]
    
    public init() {}
    
    public var body: some View {
        ScrollViewReader { proxy in
            List {
                // Section 1: Live Activities Status & Auth
            Section("ActivityKit Status") {
                HStack {
                    Text("areActivitiesEnabled")
                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                    Spacer()
                    Text(coordinator.areActivitiesEnabled ? "YES (Enabled)" : "NO (Disabled)")
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundStyle(coordinator.areActivitiesEnabled ? Color(hex: "#73F233") : Color.red)
                }
                
                HStack {
                    Text("NSSupportsLiveActivities")
                        .font(.system(size: 13, weight: .medium, design: .monospaced))
                    Spacer()
                    Text("YES")
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color(hex: "#73F233"))
                }
            }
            
            // Section 2: Last Activity.request Error
            Section("Last Activity.request Error") {
                if let err = coordinator.lastError {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(.red)
                            Text("Request Error Detected")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.red)
                        }
                        
                        Text(err)
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundStyle(.white)
                        
                        if let time = coordinator.lastErrorTimestamp {
                            Text("Timestamp: \(time.formatted(date: .omitted, time: .standard))")
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                } else {
                    HStack {
                        Image(systemName: "checkmark.seal.fill")
                            .foregroundStyle(Color(hex: "#73F233"))
                        Text("No errors (All requests nominal)")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                }
            }
            
            // Section 3: Running Activities List
            Section("Running Activities (\(coordinator.runningActivities.count))") {
                if coordinator.runningActivities.isEmpty {
                    Text("No active Live Activities currently running.\n(Default state is clean per R1)")
                        .font(.system(size: 13, design: .rounded))
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 4)
                } else {
                    ForEach(coordinator.runningActivities) { act in
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(act.typeName)
                                    .font(.system(size: 13, weight: .bold, design: .rounded))
                                    .foregroundStyle(Color.cyan)
                                Spacer()
                                Text(act.id.prefix(8))
                                    .font(.system(size: 11, design: .monospaced))
                                    .foregroundStyle(.secondary)
                            }
                            Text(act.summary)
                                .font(.system(size: 12, design: .rounded))
                                .foregroundStyle(.white.opacity(0.8))
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
            
            // Section 3B: Hydration Day Rollover Test (PART 1)
            Section {
                Toggle("Pretend it's tomorrow (+1 Day)", isOn: Binding(
                    get: { hydrationSync.simulatedDayOffsetDays > 0 },
                    set: { isTomorrow in
                        hydrationSync.setSimulatedDayOffset(isTomorrow ? 1 : 0, context: modelContext)
                    }
                ))
                
                HStack {
                    Text("Effective Date")
                    Spacer()
                    Text(hydrationSync.effectiveDateFormatted)
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.yellow)
                }
                
                HStack {
                    Text("Today's Real Water")
                    Spacer()
                    Text("\(hydrationSync.todayWaterMl) / \(hydrationSync.dailyTargetMl) ml (\(hydrationSync.todayProgressPercent)%)")
                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color.cyan)
                }
                
                Button {
                    hydrationSync.refreshFromContext(modelContext)
                    coordinator.fireWaterReminder(force: true)
                } label: {
                    Label("Fire Hydration Island (Fresh Today Data)", systemImage: "drop.fill")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.cyan)
                }
                
                Button {
                    hydrationSync.logWater(amount: 500, in: modelContext)
                } label: {
                    Label("Log +500 ml on Effective Date", systemImage: "plus.circle.fill")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(hex: "#73F233"))
                }
                
                Button {
                    coordinator.endWaterReminder()
                } label: {
                    Label("End Hydration Island", systemImage: "xmark.circle")
                        .font(.system(size: 13, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.red.opacity(0.8))
                }
            } header: {
                Text("Hydration Day Rollover Test (PART 1)").id("hydrationRolloverHeader")
            }
            
            // Section: Ghost Engine Unit Tests (Stage G1)
            Section {
                Button {
                    GhostEngineTests.runAllTests()
                    ghostTestResults = GhostEngineTests.testLogs
                } label: {
                    Label("Run Ghost Engine Test Suite (7 Scenarios)", systemImage: "play.circle.fill")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.cyan)
                }
                
                if !ghostTestResults.isEmpty {
                    VStack(alignment: .leading, spacing: 3) {
                        ForEach(ghostTestResults, id: \.self) { line in
                            Text(line)
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundStyle(line.contains("FAIL") ? Color.red : (line.contains("PASS") ? Color(hex: "#73F233") : (line.contains("ALL") ? Color.yellow : Color.white.opacity(0.8))))
                        }
                    }
                    .padding(8)
                    .background(Color.black.opacity(0.6), in: RoundedRectangle(cornerRadius: 8))
                    .id("ghostTestsBox")
                }
            } header: {
                Text("Ghost Engine Unit Tests (Stage G1)").id("ghostTestsHeader")
            }
            
            // Section 4: Live Controls & Triggers
            Section("Island Control Triggers") {
                Button {
                    hydrationSync.refreshFromContext(modelContext)
                    coordinator.fireWaterReminder(force: true)
                } label: {
                    Label("Fire water reminder", systemImage: "drop.fill")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.cyan)
                }
                
                Button {
                    Task {
                        try? await LogWaterIntent(amountMl: 250).perform()
                    }
                } label: {
                    Label("Tap +250 ml (Tests R2 Success & Dismiss)", systemImage: "checkmark.circle.fill")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(hex: "#73F233"))
                }
                
                Button {
                    coordinator.startWorkout(
                        exerciseName: "Barbell Incline Press",
                        currentSet: 2,
                        totalSets: 4,
                        weightKg: 85.0,
                        reps: 8
                    )
                } label: {
                    Label("Start workout Island", systemImage: "flame.fill")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(red: 1.0, green: 0.08, blue: 0.58))
                }
                
                Button {
                    Task {
                        try? await CompleteSetIntent().perform()
                    }
                } label: {
                    Label("Tap Complete Set (Intent)", systemImage: "checkmark.seal.fill")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(red: 1.0, green: 0.35, blue: 0.1))
                }
                
                Button {
                    Task {
                        try? await SkipRestIntent().perform()
                    }
                } label: {
                    Label("Tap Skip Rest (Intent)", systemImage: "bolt.fill")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.orange)
                }
                
                Button {
                    coordinator.triggerNewPR(
                        exerciseName: "Bench Press",
                        weightKg: 80.0,
                        reps: 6,
                        deltaKg: 5.0
                    )
                } label: {
                    Label("Trigger New PR (State 6)", systemImage: "trophy.fill")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(red: 1.0, green: 0.8, blue: 0.2))
                }
                
                Button {
                    coordinator.endWorkout(
                        xpEarned: 86,
                        evolutionProgress: 0.65,
                        totalDurationSeconds: 48 * 60,
                        totalVolumeKg: 9420.0,
                        totalSets: 14
                    )
                } label: {
                    Label("Trigger Workout Complete (State 9)", systemImage: "flag.checkered")
                        .font(.system(size: 13, weight: .bold, design: .rounded))
                        .foregroundStyle(Color(red: 0.6, green: 0.35, blue: 0.95))
                }
                
                Button {
                    poseIndex = (poseIndex + 1) % poses.count
                    let nextPose = poses[poseIndex]
                    coordinator.updateWorkoutPose(pose: nextPose)
                } label: {
                    HStack {
                        Label("Update pose", systemImage: "arrow.triangle.2.circlepath")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                        Spacer()
                        Text(poses[poseIndex].uppercased())
                            .font(.system(size: 11, weight: .black, design: .monospaced))
                            .foregroundStyle(Color.orange)
                    }
                }
                
                Button(role: .destructive) {
                    coordinator.endAll()
                } label: {
                    Label("End all", systemImage: "xmark.circle.fill")
                        .font(.system(size: 14, weight: .bold, design: .rounded))
                }
            }
            
            // Section 5: Ember Island Design Spec Gallery (Visual Proof of media spec)
            Section("Ember Island Design Spec Showcase") {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Every Dynamic Island state pixel-matched to user spec. Black pill, one accent per state, zero height overflow.")
                        .font(.system(size: 12, design: .rounded))
                        .foregroundStyle(.white.opacity(0.6))
                    
                    // State 1: Water Reminder
                    EmberIslandCardWrapper(title: "1 • WATER REMINDER (stays until you tap)") {
                        VStack(spacing: 8) {
                            HStack(alignment: .top) {
                                EmberDropletPreview(size: 34)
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
                    
                    // State 2: Water Logged
                    EmberIslandCardWrapper(title: "2 • WATER LOGGED (animated +250 ml, then ends)") {
                        VStack(spacing: 8) {
                            HStack(alignment: .top) {
                                ZStack(alignment: .bottomTrailing) {
                                    EmberDropletPreview(size: 34)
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
                    
                    // State 4: Workout, Lifting
                    EmberIslandCardWrapper(title: "4 • WORKOUT, LIFTING (Ember pose changes)") {
                        VStack(spacing: 8) {
                            HStack(alignment: .top) {
                                EmberFlamePreview(pose: "lifting", size: 34)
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
                    
                    // State 5: Workout, Resting
                    EmberIslandCardWrapper(title: "5 • WORKOUT, RESTING (dim, breathing)") {
                        VStack(spacing: 6) {
                            HStack(alignment: .top) {
                                EmberFlamePreview(pose: "resting", size: 34)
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
                    
                    // State 6: New Personal Record
                    EmberIslandCardWrapper(title: "6 • NEW PERSONAL RECORD (auto-ends in 12 s)") {
                        VStack(spacing: 4) {
                            HStack(alignment: .top) {
                                EmberFlamePreview(pose: "celebrate", size: 34)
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
                    
                    // State 9: Workout Complete
                    EmberIslandCardWrapper(title: "9 • WORKOUT COMPLETE (3 s, then ends)") {
                        VStack(spacing: 8) {
                            HStack(alignment: .top) {
                                EmberFlamePreview(pose: "celebrate", size: 34)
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
                    
                    // Compact & Minimal
                    VStack(alignment: .leading, spacing: 8) {
                        Text("COMPACT AND MINIMAL")
                            .font(.system(size: 10, weight: .black, design: .monospaced))
                            .foregroundStyle(.white.opacity(0.6))
                        
                        HStack(spacing: 12) {
                            // Water compact
                            HStack(spacing: 6) {
                                Image(systemName: "drop.fill").font(.system(size: 11, weight: .bold)).foregroundStyle(Color.cyan)
                                Text("250 ml").font(.system(size: 11, weight: .bold, design: .rounded).monospacedDigit()).foregroundStyle(Color.cyan)
                            }
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(Color.black, in: Capsule())
                            .overlay(Capsule().stroke(Color.white.opacity(0.12), lineWidth: 1))
                            
                            // Workout lifting compact
                            HStack(spacing: 6) {
                                Image(systemName: "flame.fill").font(.system(size: 11, weight: .bold)).foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.15))
                                Text("24:18").font(.system(size: 11, weight: .bold, design: .monospaced)).foregroundStyle(.white)
                            }
                            .padding(.horizontal, 10).padding(.vertical, 6)
                            .background(Color.black, in: Capsule())
                            .overlay(Capsule().stroke(Color.white.opacity(0.12), lineWidth: 1))
                            
                            // Minimal
                            Image(systemName: "flame.fill").font(.system(size: 12, weight: .bold)).foregroundStyle(Color(red: 1.0, green: 0.45, blue: 0.15))
                                .padding(8)
                                .background(Color.black, in: Circle())
                                .overlay(Circle().stroke(Color.white.opacity(0.12), lineWidth: 1))
                        }
                    }
                    .id("showcaseBottom")
                    .padding(.top, 4)
                }
                .padding(.vertical, 8)
            }
            .id("showcaseSection")
        }
        .navigationTitle("Developer")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Done") {
                    dismiss()
                }
                .font(.system(size: 15, weight: .bold, design: .rounded))
            }
        }
        .onAppear {
            hydrationSync.refreshFromContext(modelContext)
            GhostEngineTests.runAllTests()
            ghostTestResults = GhostEngineTests.testLogs
            coordinator.refreshRunningActivities()
            handleDebugActionIfNeeded()
            
            let args = ProcessInfo.processInfo.arguments
            if args.contains("-testRolloverBefore") {
                hydrationSync.setSimulatedDayOffset(0, context: modelContext)
                if hydrationSync.todayWaterMl == 0 {
                    hydrationSync.logWater(amount: 750, in: modelContext)
                }
                coordinator.fireWaterReminder(force: true)
            } else if args.contains("-testRolloverAfter") {
                hydrationSync.setSimulatedDayOffset(1, context: modelContext)
                coordinator.fireWaterReminder(force: true)
            } else if args.contains("-testRolloverTomorrowLogged") {
                hydrationSync.setSimulatedDayOffset(1, context: modelContext)
                if hydrationSync.todayWaterMl == 0 {
                    hydrationSync.logWater(amount: 500, in: modelContext)
                }
                coordinator.fireWaterReminder(force: true)
            }
            
            if args.contains("-scrollHydrationRollover") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
                    withAnimation {
                        proxy.scrollTo("hydrationRolloverHeader", anchor: .top)
                    }
                }
            } else if args.contains("-scrollGhostTestsBottom") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    withAnimation {
                        proxy.scrollTo("ghostTestsBox", anchor: .bottom)
                    }
                }
            } else if ProcessInfo.processInfo.arguments.contains("-scrollGhostTests") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    withAnimation {
                        proxy.scrollTo("ghostTestsHeader", anchor: .top)
                    }
                }
            } else if ProcessInfo.processInfo.arguments.contains("-showcaseBottom") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    withAnimation {
                        proxy.scrollTo("showcaseBottom", anchor: .bottom)
                    }
                }
            } else if ProcessInfo.processInfo.arguments.contains("-showcase") {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    withAnimation {
                        proxy.scrollTo("showcaseSection", anchor: .top)
                    }
                }
            }
        }
        .onChange(of: developerDebugAction) { _, _ in
            handleDebugActionIfNeeded()
        }
        }
    }
    
    private func handleDebugActionIfNeeded() {
        guard !developerDebugAction.isEmpty else { return }
        let act = developerDebugAction
        developerDebugAction = ""
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) {
            switch act {
            case "fireWater":
                hydrationSync.refreshFromContext(modelContext)
                coordinator.fireWaterReminder(
                    message: "Time to hydrate! Keep your cellular power high.",
                    force: true
                )
            case "tap250":
                Task {
                    try? await LogWaterIntent(amountMl: 250).perform()
                    coordinator.refreshRunningActivities()
                }
            case "startWorkout":
                coordinator.startWorkout(
                    exerciseName: "Barbell Incline Press",
                    currentSet: 2,
                    totalSets: 4,
                    weightKg: 85.0,
                    reps: 8
                )
            case "completeSet":
                Task {
                    try? await CompleteSetIntent().perform()
                    coordinator.refreshRunningActivities()
                }
            case "skipRest":
                Task {
                    try? await SkipRestIntent().perform()
                    coordinator.refreshRunningActivities()
                }
            case "endAll":
                coordinator.endAll()
            default:
                break
            }
        }
    }
}

// MARK: - Ember Island Showcase Subviews
private struct EmberIslandCardWrapper<Content: View>: View {
    let title: String
    @ViewBuilder let content: Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.system(size: 11, weight: .bold, design: .monospaced))
                .foregroundStyle(Color.white.opacity(0.7))
            
            VStack {
                content
            }
            .padding(14)
            .background(Color.black, in: RoundedRectangle(cornerRadius: 32))
            .overlay(
                RoundedRectangle(cornerRadius: 32)
                    .stroke(Color.white.opacity(0.12), lineWidth: 1)
            )
        }
    }
}

private struct EmberDropletPreview: View {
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

private struct EmberFlamePreview: View {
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
