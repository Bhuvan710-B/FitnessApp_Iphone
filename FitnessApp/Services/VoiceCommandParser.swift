import Foundation

// MARK: - Parsed Voice Intent
public enum VoiceParsedResult: Equatable {
    case water(amountMl: Int, textSummary: String)
    case workoutSet(exerciseName: String, weightKg: Double, reps: Int, isRepeat: Bool, textSummary: String)
    case workoutAction(action: VoiceWorkoutAction, textSummary: String)
    case meal(name: String, calories: Int, protein: Double, carbs: Double, fat: Double, textSummary: String)
    case undo(textSummary: String)
    case needsClarification(prompt: String, transcript: String)
    case unknown(transcript: String)
}

public enum VoiceWorkoutAction: String, CaseIterable {
    case start = "Start Workout"
    case end = "End Workout"
    case skipRest = "Skip Rest"
}

// MARK: - Voice Command NLP Parser
public struct VoiceCommandParser {
    
    // Exercise Alias Map for messy spoken phrases
    public static let exerciseAliases: [String: String] = [
        "bench": "Barbell Bench Press",
        "bench press": "Barbell Bench Press",
        "flat bench": "Barbell Bench Press",
        "incline bench": "Incline Dumbbell Press",
        "incline press": "Incline Dumbbell Press",
        "incline dumbbell": "Incline Dumbbell Press",
        "squat": "Barbell Squat",
        "squats": "Barbell Squat",
        "back squat": "Barbell Squat",
        "front squat": "Barbell Squat",
        "deadlift": "Conventional Deadlift",
        "deadlifts": "Conventional Deadlift",
        "romanian deadlift": "Romanian Deadlift",
        "rdl": "Romanian Deadlift",
        "overhead press": "Overhead Press (OHP)",
        "ohp": "Overhead Press (OHP)",
        "shoulder press": "Overhead Press (OHP)",
        "military press": "Overhead Press (OHP)",
        "pull up": "Pull-Up",
        "pull ups": "Pull-Up",
        "pullup": "Pull-Up",
        "chin up": "Chin-Up",
        "lat pulldown": "Lat Pulldown",
        "pulldown": "Lat Pulldown",
        "bicep curl": "Bicep Curls",
        "bicep curls": "Bicep Curls",
        "curls": "Bicep Curls",
        "dumbbell curl": "Bicep Curls",
        "hammer curl": "Hammer Curls",
        "hammer curls": "Hammer Curls",
        "tricep pushdown": "Tricep Rope Pushdown",
        "pushdown": "Tricep Rope Pushdown",
        "tricep extension": "Overhead Tricep Extension",
        "cable row": "Seated Cable Row",
        "barbell row": "Barbell Bent-Over Row",
        "bent over row": "Barbell Bent-Over Row",
        "leg press": "Leg Press",
        "leg extension": "Leg Extension",
        "leg curl": "Hamstring Leg Curl",
        "hamstring curl": "Hamstring Leg Curl",
        "lateral raise": "Dumbbell Lateral Raise",
        "lateral raises": "Dumbbell Lateral Raise",
        "side raise": "Dumbbell Lateral Raise",
        "calf raise": "Standing Calf Raise",
        "dips": "Dips"
    ]
    
    // Standard Common Foods for messy cooking/meal speech
    public static let commonFoods: [String: (calories: Int, protein: Double, carbs: Double, fat: Double)] = [
        "two eggs and toast": (240, 15.0, 18.0, 11.0),
        "2 eggs and toast": (240, 15.0, 18.0, 11.0),
        "eggs and toast": (240, 15.0, 18.0, 11.0),
        "egg and toast": (160, 9.0, 15.0, 6.0),
        "1 egg and toast": (160, 9.0, 15.0, 6.0),
        "two eggs": (140, 12.0, 1.0, 10.0),
        "2 eggs": (140, 12.0, 1.0, 10.0),
        "1 egg": (70, 6.0, 0.5, 5.0),
        "3 eggs": (210, 18.0, 1.5, 15.0),
        "three eggs": (210, 18.0, 1.5, 15.0),
        "protein shake": (140, 27.0, 3.0, 1.5),
        "whey protein": (130, 25.0, 2.0, 1.0),
        "chicken and rice": (520, 48.0, 62.0, 6.0),
        "chicken breast": (260, 42.0, 0.0, 5.0),
        "rice bowl": (320, 6.0, 68.0, 2.0),
        "oatmeal": (240, 8.0, 42.0, 4.0),
        "oatmeal with banana": (320, 9.0, 64.0, 4.5),
        "banana": (105, 1.3, 27.0, 0.3),
        "greek yogurt": (130, 17.0, 6.0, 0.5),
        "salmon and rice": (540, 42.0, 55.0, 16.0),
        "steak and potatoes": (650, 52.0, 42.0, 26.0),
        "protein bar": (210, 20.0, 22.0, 7.0),
        "peanut butter toast": (280, 10.0, 26.0, 16.0),
        "apple": (95, 0.5, 25.0, 0.3)
    ]
    
    // Word to number mapper
    public static func wordsToNumbers(_ text: String) -> String {
        var str = text.lowercased()
        let mapping: [(String, String)] = [
            ("one hundred and fifty", "150"),
            ("one hundred and twenty", "120"),
            ("one hundred", "100"),
            ("ninety five", "95"),
            ("eighty five", "85"),
            ("seventy five", "75"),
            ("sixty five", "65"),
            ("fifty five", "55"),
            ("forty five", "45"),
            ("thirty five", "35"),
            ("twenty five", "25"),
            ("twenty four", "24"),
            ("twenty two", "22"),
            ("twenty", "20"),
            ("ninety", "90"),
            ("eighty", "80"),
            ("seventy", "70"),
            ("sixty", "60"),
            ("fifty", "50"),
            ("forty", "40"),
            ("thirty", "30"),
            ("nineteen", "19"),
            ("eighteen", "18"),
            ("seventeen", "17"),
            ("sixteen", "16"),
            ("fifteen", "15"),
            ("fourteen", "14"),
            ("thirteen", "13"),
            ("twelve", "12"),
            ("eleven", "11"),
            ("ten", "10"),
            ("nine", "9"),
            ("eight", "8"),
            ("seven", "7"),
            ("six", "6"),
            ("five", "5"),
            ("four", "4"),
            ("three", "3"),
            ("two", "2"),
            ("one", "1"),
            ("zero", "0"),
            ("a half", "0.5"),
            ("half a liter", "500 ml"),
            ("a liter", "1000 ml"),
            ("one liter", "1000 ml"),
            ("1 liter", "1000 ml"),
            ("a glass of water", "250 ml water"),
            ("a bottle of water", "500 ml water")
        ]
        
        for (word, num) in mapping {
            str = str.replacingOccurrences(of: "\\b\(word)\\b", with: num, options: .regularExpression)
        }
        return str
    }
    
    public static func parse(rawTranscript: String) -> VoiceParsedResult {
        let trimmed = rawTranscript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return .unknown(transcript: "")
        }
        
        let normalized = wordsToNumbers(trimmed)
        let lower = normalized.lowercased()
        
        // 1. Undo Detection
        if lower == "undo" || lower.starts(with: "undo") || lower.contains("revert") || lower.contains("cancel that") {
            return .undo(textSummary: "Undo last action")
        }
        
        // 2. Workout Control Actions
        if lower.contains("start workout") || lower.contains("begin workout") {
            return .workoutAction(action: .start, textSummary: "Start Live Workout")
        }
        if lower.contains("end workout") || lower.contains("finish workout") || lower.contains("stop workout") {
            return .workoutAction(action: .end, textSummary: "Finish Live Workout")
        }
        if lower.contains("skip rest") || lower.contains("stop rest") {
            return .workoutAction(action: .skipRest, textSummary: "Skip Rest Timer")
        }
        
        // 3. "Same again" / Repeat last set
        if lower.contains("same again") || lower.contains("repeat last set") || lower.contains("repeat set") || lower == "same" || lower == "repeat" {
            return .workoutSet(exerciseName: "", weightKg: 0, reps: 0, isRepeat: true, textSummary: "Repeat last set (same weight & reps)")
        }
        
        // 4. Hydration / Water Detection (avoid misrouting e.g. "drank 1 protein shake" as water)
        let sortedFoodKeys = commonFoods.keys.sorted { $0.count > $1.count }
        let mentionsFoodWithoutWater = sortedFoodKeys.contains(where: { lower.contains($0) }) && !lower.contains("water") && !lower.contains("ml") && !lower.contains("liter") && !lower.contains("litre")
        if !mentionsFoodWithoutWater && (lower.contains("water") || lower.contains("drank") || lower.contains("sip") || lower.contains("ml") || lower.contains("liter") || lower.contains("litre")) {
            if let waterAmount = extractWaterAmount(from: lower) {
                return .water(amountMl: waterAmount, textSummary: "Log \(waterAmount) ml of water")
            }
        }
        
        // 5. Workout Set Detection ("Bench press 60 kg 8 reps", "60 kilos for 8 reps", "100 kg 5")
        if let set = extractWorkoutSet(from: lower, originalWords: trimmed) {
            return set
        }
        
        // 6. Food / Nutrition Detection ("Had two eggs and toast", "protein shake", "chicken and rice")
        if let meal = extractMeal(from: lower) {
            return meal
        }
        
        // 7. If exercise mentioned without weight or reps, ask kindly (longest alias first)
        for alias in exerciseAliases.keys.sorted(by: { $0.count > $1.count }) {
            if lower.contains(alias), let fullName = exerciseAliases[alias] {
                return .needsClarification(prompt: "Which weight and reps did you do for \(fullName)?", transcript: trimmed)
            }
        }
        
        // Unrecognized fallback
        return .unknown(transcript: trimmed)
    }
    
    // MARK: - Extractors
    
    private static func extractWaterAmount(from text: String) -> Int? {
        // e.g. "500 ml", "drank 500", "1000 ml", "1.5 liters"
        let pattern = #"(\d+(?:\.\d+)?)\s*(ml|milliliters|millilitres|l|liters|litres|litre|liter)?"#
        if let regex = try? NSRegularExpression(pattern: pattern, options: .caseInsensitive) {
            let nsText = text as NSString
            let matches = regex.matches(in: text, options: [], range: NSRange(location: 0, length: nsText.length))
            for match in matches {
                if let numRange = Range(match.range(at: 1), in: text), let val = Double(text[numRange]) {
                    var unit = ""
                    if match.numberOfRanges > 2, match.range(at: 2).location != NSNotFound, let uRange = Range(match.range(at: 2), in: text) {
                        unit = text[uRange].lowercased()
                    }
                    if unit.starts(with: "l") && !unit.starts(with: "ml") {
                        return min(5000, max(25, Int(round(val * 1000.0))))
                    }
                    return min(5000, max(25, Int(round(val))))
                }
            }
        }
        return nil
    }
    
    private static func extractWorkoutSet(from text: String, originalWords: String) -> VoiceParsedResult? {
        // Find exercise name
        var detectedExercise = "Exercise"
        var matchedAliasLength = 0
        
        for (alias, fullName) in exerciseAliases {
            if text.contains(alias) && alias.count > matchedAliasLength {
                detectedExercise = fullName
                matchedAliasLength = alias.count
            }
        }
        
        // Look for numbers for weight and reps
        // Patterns: "60 kg 8 reps", "60 kilos 8", "60kg x 8", "60 for 8", "8 reps 60 kg"
        let weightPattern = #"(\d+(?:\.\d+)?)\s*(?:kg|kilos|kilograms|lbs|pounds)?"#
        let repsPattern = #"(\d+)\s*(?:reps|rep)?"#
        
        // Extract all numbers
        let numRegex = try? NSRegularExpression(pattern: #"\b(\d+(?:\.\d+)?)\b"#)
        let nsText = text as NSString
        let matches = numRegex?.matches(in: text, options: [], range: NSRange(location: 0, length: nsText.length)) ?? []
        let numbers = matches.compactMap { match -> Double? in
            let r = match.range(at: 1)
            return Double(nsText.substring(with: r))
        }
        
        // If we have explicit "kg" or "kilos"
        var weight: Double? = nil
        var reps: Int? = nil
        
        let kgRegex = try? NSRegularExpression(pattern: #"(\d+(?:\.\d+)?)\s*(?:kg|kilos|kilograms|lbs|pounds)"#)
        if let kgMatch = kgRegex?.firstMatch(in: text, options: [], range: NSRange(location: 0, length: nsText.length)) {
            weight = Double(nsText.substring(with: kgMatch.range(at: 1)))
        }
        
        let repRegex = try? NSRegularExpression(pattern: #"(\d+)\s*(?:reps|rep)"#)
        if let rMatch = repRegex?.firstMatch(in: text, options: [], range: NSRange(location: 0, length: nsText.length)) {
            reps = Int(nsText.substring(with: rMatch.range(at: 1)))
        }
        
        // Fallback to sequential numbers: e.g. "bench 60 8" -> 60 kg, 8 reps
        if weight == nil && reps == nil && numbers.count >= 2 {
            weight = numbers[0]
            reps = Int(numbers[1])
        } else if weight == nil && reps != nil {
            if let firstOther = numbers.first(where: { $0 != Double(reps!) }) {
                weight = firstOther
            }
        } else if weight != nil && reps == nil {
            if let firstOther = numbers.first(where: { $0 != weight! }) {
                reps = Int(firstOther)
            }
        }
        
        if matchedAliasLength > 0 && weight != nil && reps != nil {
            let clampedWeight = max(0.0, min(1000.0, weight!))
            let clampedReps = max(1, min(100, reps!))
            let summary = "\(detectedExercise): \(String(format: "%g", clampedWeight)) kg × \(clampedReps) reps"
            return .workoutSet(exerciseName: detectedExercise, weightKg: clampedWeight, reps: clampedReps, isRepeat: false, textSummary: summary)
        }
        
        // If user said "60 kg for 8 reps" without naming exercise, ask or assign to active
        if weight != nil && reps != nil {
            let clampedWeight = max(0.0, min(1000.0, weight!))
            let clampedReps = max(1, min(100, reps!))
            return .workoutSet(exerciseName: detectedExercise == "Exercise" ? "" : detectedExercise, weightKg: clampedWeight, reps: clampedReps, isRepeat: false, textSummary: "\(String(format: "%g", clampedWeight)) kg × \(clampedReps) reps")
        }
        
        return nil
    }
    
    private static func extractMeal(from text: String) -> VoiceParsedResult? {
        // Longest key match first for deterministic matching ("oatmeal with banana" before "oatmeal")
        for foodName in commonFoods.keys.sorted(by: { $0.count > $1.count }) {
            if text.contains(foodName), let macros = commonFoods[foodName] {
                let title = foodName.capitalized
                let summary = "\(title) (\(macros.calories) kcal, \(Int(macros.protein))g P)"
                return .meal(name: title, calories: macros.calories, protein: macros.protein, carbs: macros.carbs, fat: macros.fat, textSummary: summary)
            }
        }
        
        // General "had X calories" or "ate [something]"
        if text.contains("had ") || text.contains("ate ") || text.contains("ate a ") || text.contains("logged meal") {
            let clean = text.replacingOccurrences(of: "had ", with: "")
                .replacingOccurrences(of: "ate ", with: "")
                .replacingOccurrences(of: "logged meal ", with: "")
                .capitalized
            // Default estimated balanced macro calculation
            return .meal(name: clean, calories: 350, protein: 22.0, carbs: 38.0, fat: 12.0, textSummary: "\(clean) (~350 kcal)")
        }
        
        return nil
    }
}
