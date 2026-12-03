import Foundation

// MARK: - Standalone Executable Unit Test Suite for Stage G1
public final class GhostEngineTests {
    public static var testLogs: [String] = []
    
    private static func log(_ message: String) {
        testLogs.append(message)
        print(message)
    }
    
    private static func assertTest(_ condition: Bool, name: String) {
        if condition {
            log("  ✅ PASS: \(name)")
        } else {
            log("  ❌ FAIL: \(name)")
            fatalError("Test assertion failed: \(name)")
        }
    }
    
    @discardableResult
    public static func runAllTests() -> Bool {
        testLogs.removeAll()
        log("==================================================")
        log("🚀 RUNNING GHOST ENGINE UNIT TESTS (STAGE G1)")
        log("==================================================")
        
        testNoGhost()
        testEqualSets()
        testHeavierButFewerReps()
        testWarmupExclusion()
        testAvgOf3Math()
        testPartialSessionsFewerSetsThanGhost()
        testGhostWithMoreSetsThanToday()
        
        log("==================================================")
        log("🎉 ALL 7 TEST SCENARIOS PASSED WITH ZERO ERRORS!")
        log("==================================================")
        return true
    }
    
    // 1. No ghost (First time doing an exercise)
    public static func testNoGhost() {
        log("\n--- TEST 1: No Ghost (First Time Doing Exercise) ---")
        let engine = GhostEngine.shared
        let allSessions: [WorkoutSession] = []
        
        // Exercise has never been done
        let snapshot = engine.ghost(for: "Overhead Press", in: allSessions)
        assertTest(snapshot == nil, name: "Ghost snapshot is nil when no past history exists")
        
        let currentSets = [
            SetEntry(setNumber: 1, exerciseName: "Overhead Press", weightKg: 50.0, reps: 8, isCompleted: true)
        ]
        let comparison = engine.compare(currentSets: currentSets, ghost: nil, tone: .encouraging)
        assertTest(comparison.status == .none, name: "Comparison status is .none when no ghost exists")
        assertTest(comparison.encouragingMessage.contains("Setting your ghost"), name: "Message prompts setting future ghost (Rule G2)")
    }
    
    // 2. Equal sets
    public static func testEqualSets() {
        log("\n--- TEST 2: Equal Sets ---")
        let engine = GhostEngine.shared
        let ghostSets = [
            GhostSet(setNumber: 1, weightKg: 80.0, reps: 6, restSeconds: 90),
            GhostSet(setNumber: 2, weightKg: 80.0, reps: 6, restSeconds: 90),
            GhostSet(setNumber: 3, weightKg: 80.0, reps: 6, restSeconds: 90)
        ]
        let ghost = GhostSnapshot(exerciseId: "bench", exerciseName: "Barbell Bench Press", kind: .last, sets: ghostSets)
        
        let userSets = [
            SetEntry(setNumber: 1, exerciseName: "Barbell Bench Press", weightKg: 80.0, reps: 6, isCompleted: true, restSeconds: 90),
            SetEntry(setNumber: 2, exerciseName: "Barbell Bench Press", weightKg: 80.0, reps: 6, isCompleted: true, restSeconds: 90),
            SetEntry(setNumber: 3, exerciseName: "Barbell Bench Press", weightKg: 80.0, reps: 6, isCompleted: true, restSeconds: 90)
        ]
        
        let result = engine.compare(currentSets: userSets, ghost: ghost, tone: .encouraging)
        assertTest(result.status == .level, name: "Status is .level when all sets are equal")
        assertTest(result.cumulativeVolumeDelta == 0.0, name: "Cumulative volume delta is exactly 0 kg")
        assertTest(result.repsDeltaTotal == 0, name: "Total reps delta is exactly 0")
        assertTest(result.tiedSetsCount == 3, name: "Tied sets count is 3")
        assertTest(result.beatenSetsCount == 0, name: "Beaten sets count is 0")
    }
    
    // 3. Heavier but fewer reps (Fair Volume comparison per Rule G4)
    public static func testHeavierButFewerReps() {
        log("\n--- TEST 3: Heavier but Fewer Reps (Fair Volume Comparison G4) ---")
        let engine = GhostEngine.shared
        // Ghost did 70 kg x 5 reps = 350 kg volume
        let ghostSets = [
            GhostSet(setNumber: 1, weightKg: 70.0, reps: 5, restSeconds: 90)
        ]
        let ghost = GhostSnapshot(exerciseId: "bench", exerciseName: "Barbell Bench Press", kind: .last, sets: ghostSets)
        
        // User lifts 90 kg x 4 reps = 360 kg volume
        // Notice: user has 1 FEWER rep (4 vs 5), but heavier weight produces +10 kg volume!
        let userSets = [
            SetEntry(setNumber: 1, exerciseName: "Barbell Bench Press", weightKg: 90.0, reps: 4, isCompleted: true, restSeconds: 90)
        ]
        
        let result = engine.compare(currentSets: userSets, ghost: ghost, tone: .encouraging)
        assertTest(result.setDeltas[0].repsDelta == -1, name: "User has -1 rep compared to ghost")
        assertTest(result.setDeltas[0].weightDelta == 20.0, name: "User has +20 kg heavier load")
        assertTest(result.setDeltas[0].volumeDelta == 10.0, name: "User has +10 kg volume delta (360 vs 350)")
        assertTest(result.status == .ahead, name: "Status is .ahead because total volume is higher (Rule G4)")
        assertTest(result.beatenSetsCount == 1, name: "Count of sets beaten is 1")
    }
    
    // 4. Warm-up exclusion (Rule G4)
    public static func testWarmupExclusion() {
        log("\n--- TEST 4: Warm-up Exclusion (Rule G4) ---")
        let engine = GhostEngine.shared
        
        let pastSession = WorkoutSession(name: "Chest Day", isCompleted: true)
        let exLog = ExerciseLog(exerciseName: "Barbell Bench Press", primaryMuscle: .chest)
        
        // Set 1 is Warmup!
        let warmupSet = SetEntry(setNumber: 1, exerciseName: "Barbell Bench Press", weightKg: 20.0, reps: 15, isCompleted: true, isWarmup: true)
        // Set 2 & 3 are Working sets
        let workingSet1 = SetEntry(setNumber: 2, exerciseName: "Barbell Bench Press", weightKg: 80.0, reps: 6, isCompleted: true, isWarmup: false)
        let workingSet2 = SetEntry(setNumber: 3, exerciseName: "Barbell Bench Press", weightKg: 80.0, reps: 6, isCompleted: true, isWarmup: false)
        
        exLog.sets = [warmupSet, workingSet1, workingSet2]
        pastSession.exercises = [exLog]
        
        let ghost = engine.ghost(for: "Barbell Bench Press", in: [pastSession])
        assertTest(ghost != nil, name: "Ghost successfully built from session")
        assertTest(ghost?.sets.count == 2, name: "Ghost contains only 2 sets (warmup set was excluded)")
        assertTest(ghost?.sets[0].weightKg == 80.0, name: "First ghost set is 80 kg working set, not 20 kg warmup")
        
        // Today user also does a warmup set:
        let todayWarmup = SetEntry(setNumber: 1, exerciseName: "Barbell Bench Press", weightKg: 20.0, reps: 15, isCompleted: true, isWarmup: true)
        let todayWorking1 = SetEntry(setNumber: 2, exerciseName: "Barbell Bench Press", weightKg: 82.5, reps: 6, isCompleted: true, isWarmup: false)
        
        let comparison = engine.compare(currentSets: [todayWarmup, todayWorking1], ghost: ghost, tone: .encouraging)
        assertTest(comparison.setDeltas.count == 2, name: "Comparison only matches non-warmup working sets")
        assertTest(comparison.status == .ahead, name: "User is ahead on working set (82.5 kg x 6 vs 80 kg x 6)")
    }
    
    // 5. Avg-of-3 math
    public static func testAvgOf3Math() {
        log("\n--- TEST 5: Average of Last 3 Sessions Math ---")
        let engine = GhostEngine.shared
        
        // Session 1: 80kg x 6 (rest 90s), 80kg x 6 (rest 90s)
        let s1 = WorkoutSession(name: "S1", date: Date().addingTimeInterval(-86400 * 3), isCompleted: true)
        let l1 = ExerciseLog(exerciseName: "Squat", primaryMuscle: .legs)
        l1.sets = [
            SetEntry(setNumber: 1, exerciseName: "Squat", weightKg: 80.0, reps: 6, isCompleted: true, restSeconds: 90),
            SetEntry(setNumber: 2, exerciseName: "Squat", weightKg: 80.0, reps: 6, isCompleted: true, restSeconds: 90)
        ]
        s1.exercises = [l1]
        
        // Session 2: 82.5kg x 6 (rest 90s), 82.5kg x 5 (rest 90s)
        let s2 = WorkoutSession(name: "S2", date: Date().addingTimeInterval(-86400 * 2), isCompleted: true)
        let l2 = ExerciseLog(exerciseName: "Squat", primaryMuscle: .legs)
        l2.sets = [
            SetEntry(setNumber: 1, exerciseName: "Squat", weightKg: 82.5, reps: 6, isCompleted: true, restSeconds: 90),
            SetEntry(setNumber: 2, exerciseName: "Squat", weightKg: 82.5, reps: 5, isCompleted: true, restSeconds: 90)
        ]
        s2.exercises = [l2]
        
        // Session 3: 85kg x 5 (rest 90s), 85kg x 5 (rest 90s)
        let s3 = WorkoutSession(name: "S3", date: Date().addingTimeInterval(-86400 * 1), isCompleted: true)
        let l3 = ExerciseLog(exerciseName: "Squat", primaryMuscle: .legs)
        l3.sets = [
            SetEntry(setNumber: 1, exerciseName: "Squat", weightKg: 85.0, reps: 5, isCompleted: true, restSeconds: 90),
            SetEntry(setNumber: 2, exerciseName: "Squat", weightKg: 85.0, reps: 5, isCompleted: true, restSeconds: 90)
        ]
        s3.exercises = [l3]
        
        let ghost = engine.ghost(for: "Squat", kind: .avg3, in: [s3, s2, s1])
        assertTest(ghost != nil, name: "Avg3 ghost built")
        assertTest(ghost?.sets.count == 2, name: "Avg3 ghost has 2 sets")
        
        // Set 1 weight: (80 + 82.5 + 85) / 3 = 82.5 kg
        // Set 1 reps: (6 + 6 + 5) / 3 = 5.67 -> rounds to 6 reps
        assertTest(ghost?.sets[0].weightKg == 82.5, name: "Set 1 average weight is 82.5 kg")
        assertTest(ghost?.sets[0].reps == 6, name: "Set 1 average reps is 6 reps")
        
        // Set 2 weight: (80 + 82.5 + 85) / 3 = 82.5 kg
        // Set 2 reps: (6 + 5 + 5) / 3 = 5.33 -> rounds to 5 reps
        assertTest(ghost?.sets[1].weightKg == 82.5, name: "Set 2 average weight is 82.5 kg")
        assertTest(ghost?.sets[1].reps == 5, name: "Set 2 average reps is 5 reps")
    }
    
    // 6. Partial sessions (Fewer sets than ghost)
    public static func testPartialSessionsFewerSetsThanGhost() {
        log("\n--- TEST 6: Partial Sessions (Fewer Sets Than Ghost) ---")
        let engine = GhostEngine.shared
        // Ghost has 4 sets of 80 kg x 6 = 1,920 kg
        let ghostSets = [
            GhostSet(setNumber: 1, weightKg: 80.0, reps: 6),
            GhostSet(setNumber: 2, weightKg: 80.0, reps: 6),
            GhostSet(setNumber: 3, weightKg: 80.0, reps: 6),
            GhostSet(setNumber: 4, weightKg: 80.0, reps: 6)
        ]
        let ghost = GhostSnapshot(exerciseId: "bench", exerciseName: "Barbell Bench Press", kind: .last, sets: ghostSets)
        
        // User only completes 2 sets today
        let userSets = [
            SetEntry(setNumber: 1, exerciseName: "Barbell Bench Press", weightKg: 80.0, reps: 6, isCompleted: true),
            SetEntry(setNumber: 2, exerciseName: "Barbell Bench Press", weightKg: 80.0, reps: 6, isCompleted: true)
        ]
        
        // In-progress comparison of completed sets
        let comparison = engine.compare(currentSets: userSets, ghost: ghost, tone: .encouraging)
        assertTest(comparison.status == .level, name: "Status on completed sets is .level")
        assertTest(comparison.cumulativeVolumeDelta == 0.0, name: "Completed sets delta is 0 kg")
        
        // Final score calculation when session finishes:
        let session = WorkoutSession(name: "Workout", isCompleted: true)
        let logItem = ExerciseLog(exerciseName: "Barbell Bench Press", primaryMuscle: .chest)
        logItem.sets = userSets
        session.exercises = [logItem]
        
        let score = engine.finalScore(exerciseName: "Barbell Bench Press", session: session, ghost: ghost, tone: .encouraging)
        assertTest(score.totalVolumeDelta == -960.0, name: "Final total volume delta is -960 kg (960 vs 1920)")
        assertTest(!score.isWinner, name: "Ghost won this round")
        assertTest(!score.summaryMessage.contains("failed"), name: "Message has zero shame/failure words (Rule G1)")
        assertTest(score.summaryMessage.contains("Close one") || score.summaryMessage.contains("next time"), name: "Message is encouraging")
    }
    
    // 7. Ghost with more sets than today
    public static func testGhostWithMoreSetsThanToday() {
        log("\n--- TEST 7: Ghost With More Sets Than Today ---")
        let engine = GhostEngine.shared
        
        // Ghost has 5 sets
        let ghostSets = (1...5).map { GhostSet(setNumber: $0, weightKg: 60.0, reps: 10) }
        let ghost = GhostSnapshot(exerciseId: "row", exerciseName: "Barbell Row", kind: .best, sets: ghostSets)
        
        // User is doing a 3-set workout today
        let userSets = [
            SetEntry(setNumber: 1, exerciseName: "Barbell Row", weightKg: 65.0, reps: 10, isCompleted: true),
            SetEntry(setNumber: 2, exerciseName: "Barbell Row", weightKg: 65.0, reps: 10, isCompleted: true),
            SetEntry(setNumber: 3, exerciseName: "Barbell Row", weightKg: 65.0, reps: 10, isCompleted: false)
        ]
        
        let comparison = engine.compare(currentSets: userSets, ghost: ghost, tone: .encouraging)
        assertTest(comparison.totalSetsCount == 5, name: "Total sets count handles the maximum of user and ghost sets (5)")
        assertTest(comparison.setDeltas.count == 5, name: "5 delta rows produced without array out-of-bounds")
        assertTest(comparison.beatenSetsCount == 2, name: "User beat ghost on sets 1 and 2 (65kg vs 60kg)")
        assertTest(comparison.status == .ahead, name: "Overall status is .ahead for completed sets")
    }
}
