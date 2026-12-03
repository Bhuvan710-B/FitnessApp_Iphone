import Foundation
import SwiftData

// MARK: - Ghost Engine Service (Rule G1-G5: All on-device, SwiftData only, pure engine)
public final class GhostEngine {
    public static let shared = GhostEngine()
    
    private let disabledExercisesKey = "disabledGhostExercises"
    private let raceHistoryKey = "ghostRaceHistoryJSON"
    
    public init() {}
    
    // MARK: - Exercise Race Preferences (Part 3)
    public func isGhostRaceEnabled(for exerciseName: String) -> Bool {
        let disabled = UserDefaults.standard.stringArray(forKey: disabledExercisesKey) ?? []
        return !disabled.contains(where: { $0.caseInsensitiveCompare(exerciseName) == .orderedSame })
    }
    
    public func setGhostRaceEnabled(_ enabled: Bool, for exerciseName: String) {
        var disabled = UserDefaults.standard.stringArray(forKey: disabledExercisesKey) ?? []
        if enabled {
            disabled.removeAll(where: { $0.caseInsensitiveCompare(exerciseName) == .orderedSame })
        } else {
            if !disabled.contains(where: { $0.caseInsensitiveCompare(exerciseName) == .orderedSame }) {
                disabled.append(exerciseName)
            }
        }
        UserDefaults.standard.set(disabled, forKey: disabledExercisesKey)
    }
    
    // MARK: - Ghost Race Trend Tracking (Part 3)
    public func recordRace(
        exerciseName: String,
        didBeatGhost: Bool,
        volumeDeltaKg: Double,
        beatenSetsCount: Int,
        totalSetsCount: Int
    ) {
        var history = loadRaceHistory()
        let record = GhostRaceRecord(
            exerciseName: exerciseName,
            date: Date(),
            didBeatGhost: didBeatGhost,
            volumeDeltaKg: volumeDeltaKg,
            beatenSetsCount: beatenSetsCount,
            totalSetsCount: totalSetsCount
        )
        history.append(record)
        // Keep up to 50 most recent records
        if history.count > 50 {
            history = Array(history.suffix(50))
        }
        saveRaceHistory(history)
    }
    
    public func loadRaceHistory() -> [GhostRaceRecord] {
        guard let data = UserDefaults.standard.data(forKey: raceHistoryKey),
              let list = try? JSONDecoder().decode([GhostRaceRecord].self, from: data) else {
            return []
        }
        return list
    }
    
    private func saveRaceHistory(_ records: [GhostRaceRecord]) {
        if let data = try? JSONEncoder().encode(records) {
            UserDefaults.standard.set(data, forKey: raceHistoryKey)
        }
    }
    
    public var winRatePercentage: Int {
        let history = loadRaceHistory()
        guard !history.isEmpty else { return 0 }
        let wins = history.filter { $0.didBeatGhost }.count
        return Int((Double(wins) / Double(history.count)) * 100)
    }
    
    public var winTrendSummary: String {
        let history = loadRaceHistory()
        guard !history.isEmpty else { return "No completed Ghost races yet. Start lifting to track your win trend!" }
        let recent = history.suffix(10)
        let wins = recent.filter { $0.didBeatGhost }.count
        let winRate = Int((Double(wins) / Double(recent.count)) * 100)
        return "Beat Ghost in \(wins) of last \(recent.count) races (\(winRate)% Win Rate) 🔥"
    }
    
    // MARK: - 1. Fetch / Build Ghost Snapshot
    /// Builds a GhostSnapshot from past completed WorkoutSessions for an exercise.
    /// Excludes the current active session and warmup sets.
    public func ghost(
        for exerciseName: String,
        exerciseId: String? = nil,
        kind: GhostKind = .last,
        in allSessions: [WorkoutSession],
        currentSessionId: UUID? = nil
    ) -> GhostSnapshot? {
        // Check if ghost race is enabled for this exercise (Part 3)
        guard isGhostRaceEnabled(for: exerciseName) else {
            return nil
        }
        
        // Filter past completed sessions that contain this exercise
        let pastSessions = allSessions.filter { session in
            session.isCompleted && (currentSessionId == nil || session.id != currentSessionId)
        }.sorted { $0.date > $1.date }
        
        // Find matching exercise logs from history
        var matchingEntries: [(session: WorkoutSession, log: ExerciseLog, workingSets: [SetRecord])] = []
        
        for session in pastSessions {
            for log in session.exercises {
                let matchesName = log.exerciseName.trimmingCharacters(in: .whitespacesAndNewlines)
                    .caseInsensitiveCompare(exerciseName.trimmingCharacters(in: .whitespacesAndNewlines)) == .orderedSame
                let matchesId = (exerciseId != nil && !log.exerciseId.isEmpty && log.exerciseId == exerciseId)
                
                if matchesName || matchesId {
                    // Rule G4: Warm-up sets are excluded from the ghost
                    let working = log.sets
                        .filter { $0.isCompleted && !$0.isWarmup }
                        .sorted { $0.setNumber < $1.setNumber }
                    if !working.isEmpty {
                        matchingEntries.append((session, log, working))
                        break // 1 matching log per session
                    }
                }
            }
        }
        
        // Rule G2: First time doing an exercise -> no ghost
        guard !matchingEntries.isEmpty else {
            return nil
        }
        
        let targetExerciseId = exerciseId ?? matchingEntries.first?.log.exerciseId ?? UUID().uuidString
        
        switch kind {
        case .last:
            // Most recent session's working sets
            guard let mostRecent = matchingEntries.first else { return nil }
            let ghostSets = mostRecent.workingSets.enumerated().map { (idx, set) in
                GhostSet(
                    setNumber: idx + 1,
                    weightKg: set.weightKg,
                    reps: set.reps,
                    restSeconds: set.restSeconds > 0 ? set.restSeconds : 90,
                    isWarmup: false
                )
            }
            return GhostSnapshot(
                exerciseId: targetExerciseId,
                exerciseName: exerciseName,
                sourceSessionId: mostRecent.session.id,
                kind: .last,
                sets: ghostSets,
                createdAt: mostRecent.session.date
            )
            
        case .best:
            // Session with highest total working volume for this exercise
            guard let bestEntry = matchingEntries.max(by: { a, b in
                let volA = a.workingSets.reduce(0.0) { $0 + $1.volumeKg }
                let volB = b.workingSets.reduce(0.0) { $0 + $1.volumeKg }
                return volA < volB
            }) else { return nil }
            
            let ghostSets = bestEntry.workingSets.enumerated().map { (idx, set) in
                GhostSet(
                    setNumber: idx + 1,
                    weightKg: set.weightKg,
                    reps: set.reps,
                    restSeconds: set.restSeconds > 0 ? set.restSeconds : 90,
                    isWarmup: false
                )
            }
            return GhostSnapshot(
                exerciseId: targetExerciseId,
                exerciseName: exerciseName,
                sourceSessionId: bestEntry.session.id,
                kind: .best,
                sets: ghostSets,
                createdAt: bestEntry.session.date
            )
            
        case .avg3:
            // Average of up to last 3 sessions
            let sample = Array(matchingEntries.prefix(3))
            guard !sample.isEmpty else { return nil }
            
            let maxSets = sample.map { $0.workingSets.count }.max() ?? 0
            var averagedSets: [GhostSet] = []
            
            for setIdx in 0..<maxSets {
                let matchingSetsAtIdx = sample.compactMap { entry -> SetRecord? in
                    if setIdx < entry.workingSets.count {
                        return entry.workingSets[setIdx]
                    }
                    return nil
                }
                
                guard !matchingSetsAtIdx.isEmpty else { continue }
                
                let count = Double(matchingSetsAtIdx.count)
                let avgWeight = matchingSetsAtIdx.reduce(0.0) { $0 + $1.weightKg } / count
                let avgReps = Int((Double(matchingSetsAtIdx.reduce(0) { $0 + $1.reps }) / count).rounded())
                let avgRest = Int((Double(matchingSetsAtIdx.reduce(0) { $0 + $1.restSeconds }) / count).rounded())
                
                // Round weight to nearest 0.5 kg for realistic lifting load
                let roundedWeight = (avgWeight * 2.0).rounded() / 2.0
                
                averagedSets.append(
                    GhostSet(
                        setNumber: setIdx + 1,
                        weightKg: roundedWeight,
                        reps: max(1, avgReps),
                        restSeconds: max(15, avgRest > 0 ? avgRest : 90),
                        isWarmup: false
                    )
                )
            }
            
            return GhostSnapshot(
                exerciseId: targetExerciseId,
                exerciseName: exerciseName,
                sourceSessionId: sample.first?.session.id,
                kind: .avg3,
                sets: averagedSets,
                createdAt: Date()
            )
        }
    }
    
    // MARK: - 2. Compare Current Sets vs Ghost
    /// Live set-by-set and cumulative volume comparison.
    /// Follows Rule G4: compare fairly by volume (weight x reps) when weights differ.
    public func compare(
        currentSets: [SetRecord],
        ghost: GhostSnapshot?,
        tone: PersonalityTone = .encouraging
    ) -> GhostComparisonResult {
        // First time or no ghost sets
        guard let ghost = ghost, !ghost.workingSets.isEmpty else {
            return GhostComparisonResult(
                status: .none,
                cumulativeUserVolume: 0,
                cumulativeGhostVolume: 0,
                cumulativeVolumeDelta: 0,
                repsDeltaTotal: 0,
                beatenSetsCount: 0,
                tiedSetsCount: 0,
                trailingSetsCount: 0,
                currentSetNumber: 1,
                totalSetsCount: max(1, currentSets.count),
                setDeltas: [],
                encouragingMessage: tone.settingGhostMessage(exerciseName: currentSets.first?.exerciseName ?? "Exercise"),
                ghostSetSummary: "No ghost baseline yet"
            )
        }
        
        // Exclude warm-up sets from user sets (Rule G4)
        let workingUserSets = currentSets
            .filter { !$0.isWarmup }
            .sorted { $0.setNumber < $1.setNumber }
        let ghostWorkingSets = ghost.workingSets
        
        var setDeltas: [GhostSetDelta] = []
        var beatenCount = 0
        var tiedCount = 0
        var trailingCount = 0
        
        let totalCount = max(workingUserSets.count, ghostWorkingSets.count)
        
        for i in 0..<totalCount {
            let uSet = i < workingUserSets.count ? workingUserSets[i] : nil
            let gSet = i < ghostWorkingSets.count ? ghostWorkingSets[i] : nil
            
            let uWeight = uSet?.weightKg ?? 0.0
            let uReps = uSet?.reps ?? 0
            let uRest = uSet?.restSeconds ?? 90
            let uVol = uWeight * Double(uReps)
            let isCompleted = uSet?.isCompleted ?? false
            
            let gWeight = gSet?.weightKg ?? 0.0
            let gReps = gSet?.reps ?? 0
            let gRest = gSet?.restSeconds ?? 90
            let gVol = gWeight * Double(gReps)
            
            let repsDelta = uReps - gReps
            let weightDelta = uWeight - gWeight
            let volumeDelta = uVol - gVol
            let restDelta = uRest - gRest
            
            let status: GhostComparisonStatus
            if uSet != nil && gSet != nil {
                if volumeDelta > 0 {
                    status = .ahead
                    if isCompleted { beatenCount += 1 }
                } else if volumeDelta == 0 {
                    status = .level
                    if isCompleted { tiedCount += 1 }
                } else {
                    status = .behind
                    if isCompleted { trailingCount += 1 }
                }
            } else if uSet != nil && gSet == nil {
                // User has more sets than ghost!
                status = .ahead
                if isCompleted { beatenCount += 1 }
            } else {
                // Ghost has more sets than user
                status = .behind
            }
            
            setDeltas.append(
                GhostSetDelta(
                    setNumber: i + 1,
                    userWeightKg: uWeight,
                    userReps: uReps,
                    userRestSeconds: uRest,
                    ghostWeightKg: gWeight,
                    ghostReps: gReps,
                    ghostRestSeconds: gRest,
                    repsDelta: repsDelta,
                    weightDelta: weightDelta,
                    volumeDelta: volumeDelta,
                    restDeltaSeconds: restDelta,
                    status: status,
                    isUserCompleted: isCompleted
                )
            )
        }
        
        // Cumulative Volume for completed sets
        let completedUserSets = workingUserSets.filter { $0.isCompleted }
        let completedCount = completedUserSets.count
        
        let cumUserVolume = completedUserSets.reduce(0.0) { $0 + $1.volumeKg }
        // Corresponding ghost volume for the same number of completed sets
        let cumGhostVolume = ghostWorkingSets.prefix(completedCount).reduce(0.0) { $0 + $1.volumeKg }
        let cumDelta = cumUserVolume - cumGhostVolume
        
        // Total Reps Delta for completed sets
        let cumUserReps = completedUserSets.reduce(0) { $0 + $1.reps }
        let cumGhostReps = ghostWorkingSets.prefix(completedCount).reduce(0) { $0 + $1.reps }
        let totalRepsDelta = cumUserReps - cumGhostReps
        
        let overallStatus: GhostComparisonStatus
        if completedCount == 0 {
            overallStatus = .level
        } else if cumDelta > 0 {
            overallStatus = .ahead
        } else if cumDelta == 0 {
            overallStatus = .level
        } else {
            overallStatus = .behind
        }
        
        // Dynamic encouraging copy via PersonalityTone (Rule G1)
        let message: String
        switch overallStatus {
        case .ahead:
            message = tone.aheadMessage(repsDelta: totalRepsDelta, volumeDelta: cumDelta)
        case .behind:
            message = tone.behindMessage(repsDelta: totalRepsDelta, volumeDelta: cumDelta)
        case .level:
            message = tone.levelMessage()
        case .none:
            message = tone.settingGhostMessage(exerciseName: currentSets.first?.exerciseName ?? "Exercise")
        }
        
        // Next/Current ghost set summary (e.g. "Ghost 80 kg × 5")
        let activeIndex = min(completedCount, ghostWorkingSets.count - 1)
        let activeGhostSet = ghostWorkingSets.indices.contains(activeIndex) ? ghostWorkingSets[activeIndex] : nil
        let ghostSummary: String
        if let ag = activeGhostSet {
            let formattedWeight = ag.weightKg.rounded() == ag.weightKg ? "\(Int(ag.weightKg))" : String(format: "%g", ag.weightKg)
            ghostSummary = "Ghost \(formattedWeight) kg × \(ag.reps)"
        } else {
            ghostSummary = "Ghost Complete"
        }
        
        return GhostComparisonResult(
            status: overallStatus,
            cumulativeUserVolume: cumUserVolume,
            cumulativeGhostVolume: cumGhostVolume,
            cumulativeVolumeDelta: cumDelta,
            repsDeltaTotal: totalRepsDelta,
            beatenSetsCount: beatenCount,
            tiedSetsCount: tiedCount,
            trailingSetsCount: trailingCount,
            currentSetNumber: min(completedCount + 1, totalCount),
            totalSetsCount: totalCount,
            setDeltas: setDeltas,
            encouragingMessage: message,
            ghostSetSummary: ghostSummary
        )
    }
    
    // MARK: - 3. Final Session Score
    /// Calculates final volume delta vs ghost and count of sets beaten.
    public func finalScore(
        exerciseName: String,
        session: WorkoutSession,
        ghost: GhostSnapshot?,
        tone: PersonalityTone = .encouraging
    ) -> GhostFinalScore {
        guard let ghost = ghost, !ghost.workingSets.isEmpty else {
            return GhostFinalScore(
                totalVolumeDelta: 0.0,
                countOfSetsBeaten: 0,
                countOfSetsTied: 0,
                countOfSetsLost: 0,
                isWinner: true,
                summaryMessage: tone.settingGhostMessage(exerciseName: exerciseName)
            )
        }
        
        // Find the exercise in the session
        let matchingLog = session.exercises.first {
            $0.exerciseName.trimmingCharacters(in: .whitespacesAndNewlines)
                .caseInsensitiveCompare(exerciseName.trimmingCharacters(in: .whitespacesAndNewlines)) == .orderedSame
        }
        
        let completedWorkingSets = matchingLog?.sets
            .filter { $0.isCompleted && !$0.isWarmup }
            .sorted { $0.setNumber < $1.setNumber } ?? []
        let comparison = compare(currentSets: completedWorkingSets, ghost: ghost, tone: tone)
        
        let totalUserVol = completedWorkingSets.reduce(0.0) { $0 + $1.volumeKg }
        let totalGhostVol = ghost.totalVolumeKg
        let volumeDelta = totalUserVol - totalGhostVol
        let isWinner = volumeDelta >= 0
        
        let summary = tone.finalSummaryMessage(
            beatenSets: comparison.beatenSetsCount,
            totalSets: comparison.totalSetsCount,
            volumeDeltaKg: volumeDelta
        )
        
        return GhostFinalScore(
            totalVolumeDelta: volumeDelta,
            countOfSetsBeaten: comparison.beatenSetsCount,
            countOfSetsTied: comparison.tiedSetsCount,
            countOfSetsLost: comparison.trailingSetsCount,
            isWinner: isWinner,
            summaryMessage: summary
        )
    }
}
