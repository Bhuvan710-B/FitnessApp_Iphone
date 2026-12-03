import Foundation

public struct ExerciseItem: Identifiable, Codable, Hashable {
    public let id: String
    public let name: String
    public let primaryMuscle: MuscleGroup
    public let secondaryMuscles: [MuscleGroup]
    public let equipment: String
    public let difficulty: String // "Beginner", "Intermediate", "Advanced"
    public let instructions: [String]
    public let formCues: [String]
    public let defaultSets: Int
    public let defaultReps: Int
    
    public init(
        id: String,
        name: String,
        primaryMuscle: MuscleGroup,
        secondaryMuscles: [MuscleGroup] = [],
        equipment: String,
        difficulty: String,
        instructions: [String],
        formCues: [String],
        defaultSets: Int = 3,
        defaultReps: Int = 10
    ) {
        self.id = id
        self.name = name
        self.primaryMuscle = primaryMuscle
        self.secondaryMuscles = secondaryMuscles
        self.equipment = equipment
        self.difficulty = difficulty
        self.instructions = instructions
        self.formCues = formCues
        self.defaultSets = defaultSets
        self.defaultReps = defaultReps
    }
}

public struct ExerciseCatalog {
    public static let allExercises: [ExerciseItem] = [
        // MARK: - Chest
        ExerciseItem(
            id: "barbell-bench-press",
            name: "Barbell Bench Press",
            primaryMuscle: .chest,
            secondaryMuscles: [.triceps, .shoulders],
            equipment: "Barbell & Bench",
            difficulty: "Intermediate",
            instructions: [
                "Lie flat on the bench with your eyes directly under the bar.",
                "Grip the bar slightly wider than shoulder-width, arching your upper back slightly.",
                "Unrack the bar, lower it smoothly to your mid-chest while tucking elbows at 45 degrees.",
                "Press forcefully upwards until your elbows are extended without flaring shoulders."
            ],
            formCues: [
                "Keep your feet planted firmly into the floor.",
                "Retract and depress your scapulae before lifting.",
                "Drive through your heels on the ascent."
            ],
            defaultSets: 4,
            defaultReps: 8
        ),
        ExerciseItem(
            id: "incline-dumbbell-press",
            name: "Incline Dumbbell Press",
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders, .triceps],
            equipment: "Dumbbells & Incline Bench",
            difficulty: "Intermediate",
            instructions: [
                "Set bench to 30-45 degrees.",
                "Press dumbbells up over upper chest with a neutral or pronated grip.",
                "Lower with control until you feel a deep stretch in the upper pectorals.",
                "Press back up, focusing on squeezing the upper chest at the peak."
            ],
            formCues: [
                "Avoid arching your lower back off the bench.",
                "Control the 3-second eccentric descent.",
                "Do not clash the dumbbells together at the top."
            ],
            defaultSets: 3,
            defaultReps: 10
        ),
        ExerciseItem(
            id: "chest-dips",
            name: "Chest Dips",
            primaryMuscle: .chest,
            secondaryMuscles: [.triceps, .shoulders],
            equipment: "Dip Bars",
            difficulty: "Advanced",
            instructions: [
                "Mount dip bars with arms straight and shoulders packed down.",
                "Lean torso forward roughly 30 degrees to shift bias to lower pectorals.",
                "Lower until shoulders are below elbows.",
                "Drive through your palms to return to the top."
            ],
            formCues: [
                "Keep forward lean throughout the entire repetition.",
                "Avoid shrugging shoulders towards your ears."
            ],
            defaultSets: 3,
            defaultReps: 12
        ),
        ExerciseItem(
            id: "cable-crossover-fly",
            name: "Cable Fly",
            primaryMuscle: .chest,
            secondaryMuscles: [.shoulders],
            equipment: "Cable Machine",
            difficulty: "Beginner",
            instructions: [
                "Set pulleys at chest height, step forward into a staggered stance.",
                "With slight bend in elbows, bring handles together in an arc in front of chest.",
                "Squeeze pectorals for 1 second at the contraction peak, then return slowly."
            ],
            formCues: [
                "Maintain consistent elbow angle like hugging a large barrel.",
                "Do not allow weights to jerk at full stretch."
            ],
            defaultSets: 3,
            defaultReps: 15
        ),
        
        // MARK: - Back
        ExerciseItem(
            id: "barbell-deadlift",
            name: "Conventional Deadlift",
            primaryMuscle: .back,
            secondaryMuscles: [.legs, .glutes, .core],
            equipment: "Barbell & Plates",
            difficulty: "Advanced",
            instructions: [
                "Stand with mid-foot under the barbell, feet hip-width apart.",
                "Hinge at the hips and grip the bar just outside your knees.",
                "Pull slack out of the barbell, wedge hips in, and brace core.",
                "Push floor away with legs and lock out hips and knees simultaneously."
            ],
            formCues: [
                "Keep bar in contact with shins and thighs throughout.",
                "Maintain neutral spine; do not hyperextend at lockout.",
                "Brace your lats by imagining snapping the bar in half."
            ],
            defaultSets: 3,
            defaultReps: 5
        ),
        ExerciseItem(
            id: "lat-pulldown",
            name: "Lat Pulldown",
            primaryMuscle: .back,
            secondaryMuscles: [.biceps],
            equipment: "Cable Pulldown Machine",
            difficulty: "Beginner",
            instructions: [
                "Grip the bar slightly wider than shoulder width.",
                "Sit with thighs snug under pads and lean back slightly (10-15 degrees).",
                "Pull bar toward collarbone by driving elbows down and back.",
                "Pause for 1 second, then control bar smoothly back to full overhead stretch."
            ],
            formCues: [
                "Initiate movement with shoulder blades, not by pulling with biceps.",
                "Avoid excessive backward swinging."
            ],
            defaultSets: 4,
            defaultReps: 10
        ),
        ExerciseItem(
            id: "barbell-bent-over-row",
            name: "Barbell Bent-Over Row",
            primaryMuscle: .back,
            secondaryMuscles: [.biceps, .core],
            equipment: "Barbell",
            difficulty: "Intermediate",
            instructions: [
                "Hinge at hips to a 45-degree angle with a flat back.",
                "Pull bar towards belly button while pulling shoulder blades back.",
                "Hold for 1 count and lower under control."
            ],
            formCues: [
                "Do not jerk torso up to generate momentum.",
                "Keep core fully engaged throughout."
            ],
            defaultSets: 4,
            defaultReps: 8
        ),
        ExerciseItem(
            id: "seated-cable-row",
            name: "Seated Cable Row",
            primaryMuscle: .back,
            secondaryMuscles: [.biceps],
            equipment: "Cable Row Machine",
            difficulty: "Beginner",
            instructions: [
                "Sit tall with knees slightly bent and feet secured.",
                "Pull V-bar handle towards abdomen, squeezing shoulder blades together.",
                "Slowly extend arms forward for a full lat stretch."
            ],
            formCues: [
                "Keep chest proud; do not hunch lower back."
            ],
            defaultSets: 3,
            defaultReps: 12
        ),
        
        // MARK: - Shoulders
        ExerciseItem(
            id: "overhead-barbell-press",
            name: "Overhead Barbell Press",
            primaryMuscle: .shoulders,
            secondaryMuscles: [.triceps, .core],
            equipment: "Barbell",
            difficulty: "Intermediate",
            instructions: [
                "Stand with feet shoulder-width, bar resting on front deltoids.",
                "Brace glutes and abs, press bar straight up, tilting head back slightly to clear chin.",
                "Once bar passes forehead, push head through and lock out directly overhead."
            ],
            formCues: [
                "Keep wrists stacked over elbows.",
                "Do not hyperextend lower spine."
            ],
            defaultSets: 4,
            defaultReps: 6
        ),
        ExerciseItem(
            id: "dumbbell-lateral-raise",
            name: "Dumbbell Lateral Raise",
            primaryMuscle: .shoulders,
            secondaryMuscles: [],
            equipment: "Dumbbells",
            difficulty: "Beginner",
            instructions: [
                "Stand tall with dumbbells at sides and slight bend in elbows.",
                "Raise dumbbells out to sides until arms are parallel to the floor.",
                "Lead with elbows, pouring slightly like a pitcher at the top.",
                "Lower smoothly over 2 seconds."
            ],
            formCues: [
                "Do not use hip swing or bounce knees.",
                "Keep traps relaxed."
            ],
            defaultSets: 4,
            defaultReps: 15
        ),
        ExerciseItem(
            id: "face-pulls",
            name: "Rope Face Pull",
            primaryMuscle: .shoulders,
            secondaryMuscles: [.back],
            equipment: "Cable & Rope",
            difficulty: "Beginner",
            instructions: [
                "Set rope attachment at eye height.",
                "Pull rope towards eyes, separating hands and externally rotating shoulders.",
                "Hold peak contraction for 2 seconds before returning."
            ],
            formCues: [
                "Crucial for rear deltoid and rotator cuff health.",
                "Thumbs should point back behind you at completion."
            ],
            defaultSets: 3,
            defaultReps: 15
        ),
        
        // MARK: - Legs
        ExerciseItem(
            id: "barbell-back-squat",
            name: "Barbell Back Squat",
            primaryMuscle: .legs,
            secondaryMuscles: [.glutes, .core],
            equipment: "Barbell & Squat Rack",
            difficulty: "Advanced",
            instructions: [
                "Rest bar across upper traps (high bar) or rear delts (low bar).",
                "Unrack, step back, set feet slightly wider than shoulder width.",
                "Inhale deeply, brace core, and descend by breaking at hips and knees.",
                "Squat down until thighs are parallel or below parallel, then drive upward through mid-foot."
            ],
            formCues: [
                "Keep knees tracking in line with toes.",
                "Keep chest upright and maintain spinal neutrality.",
                "Drive out of the hole without knees caving in."
            ],
            defaultSets: 4,
            defaultReps: 6
        ),
        ExerciseItem(
            id: "romanian-deadlift",
            name: "Romanian Deadlift (RDL)",
            primaryMuscle: .legs,
            secondaryMuscles: [.glutes, .back],
            equipment: "Barbell or Dumbbells",
            difficulty: "Intermediate",
            instructions: [
                "Hold bar at hip level with slight unlock in knees.",
                "Push hips backwards, sliding bar down thighs while keeping back flat.",
                "Lower until you feel a deep hamstring stretch, then drive hips forward to return."
            ],
            formCues: [
                "Movement is a hip hinge, not a vertical squat.",
                "Keep the bar glued against your legs."
            ],
            defaultSets: 3,
            defaultReps: 10
        ),
        ExerciseItem(
            id: "walking-lunges",
            name: "Dumbbell Walking Lunges",
            primaryMuscle: .legs,
            secondaryMuscles: [.glutes],
            equipment: "Dumbbells",
            difficulty: "Beginner",
            instructions: [
                "Hold dumbbells by your sides.",
                "Take a long step forward and lower back knee until it lightly taps the floor.",
                "Drive through front heel to step directly into the next lunge."
            ],
            formCues: [
                "Keep torso upright and core braced.",
                "Avoid letting front knee cave inward."
            ],
            defaultSets: 3,
            defaultReps: 12
        ),
        ExerciseItem(
            id: "standing-calf-raise",
            name: "Standing Calf Raise",
            primaryMuscle: .legs,
            secondaryMuscles: [],
            equipment: "Calf Machine or Step",
            difficulty: "Beginner",
            instructions: [
                "Place balls of feet on edge of platform.",
                "Lower heels into a full, deep stretch for 2 seconds.",
                "Press up onto big toes for maximum contraction and hold for 1 second."
            ],
            formCues: [
                "Do not bounce at the bottom.",
                "Perform with strict tempo."
            ],
            defaultSets: 4,
            defaultReps: 15
        ),
        
        // MARK: - Arms (Biceps & Triceps)
        ExerciseItem(
            id: "barbell-bicep-curl",
            name: "Barbell Bicep Curl",
            primaryMuscle: .biceps,
            secondaryMuscles: [],
            equipment: "Barbell or EZ-Bar",
            difficulty: "Beginner",
            instructions: [
                "Hold bar with underhand grip shoulder-width apart.",
                "Keep elbows pinned to ribcage, curl bar upward until biceps are contracted.",
                "Squeeze for 1 count, then lower slowly over 3 seconds."
            ],
            formCues: [
                "Do not swing torso backward to lift weight.",
                "Keep wrists firm and neutral."
            ],
            defaultSets: 3,
            defaultReps: 10
        ),
        ExerciseItem(
            id: "incline-dumbbell-curl",
            name: "Incline Dumbbell Curl",
            primaryMuscle: .biceps,
            secondaryMuscles: [],
            equipment: "Dumbbells & Incline Bench",
            difficulty: "Intermediate",
            instructions: [
                "Lie back on a 45-degree incline bench with arms hanging down.",
                "Curl dumbbells up with palms facing up, feeling long-head stretch at bottom."
            ],
            formCues: [
                "Provides the deepest stretch on the long head of the bicep."
            ],
            defaultSets: 3,
            defaultReps: 12
        ),
        ExerciseItem(
            id: "tricep-rope-pushdown",
            name: "Cable Rope Pushdown",
            primaryMuscle: .triceps,
            secondaryMuscles: [],
            equipment: "Cable & Rope",
            difficulty: "Beginner",
            instructions: [
                "Attach rope to high pulley, pin elbows by your ribs.",
                "Extend arms down and flare rope outward at the bottom for peak squeeze.",
                "Return slowly until forearms are parallel to floor."
            ],
            formCues: [
                "Only forearms should move; keep upper arms motionless."
            ],
            defaultSets: 4,
            defaultReps: 12
        ),
        ExerciseItem(
            id: "skull-crushers",
            name: "Lying Tricep Extension (Skull Crusher)",
            primaryMuscle: .triceps,
            secondaryMuscles: [],
            equipment: "EZ-Bar & Flat Bench",
            difficulty: "Intermediate",
            instructions: [
                "Lie on bench holding EZ bar above chest with arms angled slightly backward.",
                "Bend elbows to lower bar towards forehead or top of head.",
                "Contract triceps to extend arms back to starting position."
            ],
            formCues: [
                "Angle upper arms back 10-15 degrees to maintain constant tension."
            ],
            defaultSets: 3,
            defaultReps: 10
        ),
        
        // MARK: - Core & Glutes
        ExerciseItem(
            id: "hanging-leg-raise",
            name: "Hanging Leg Raise",
            primaryMuscle: .core,
            secondaryMuscles: [],
            equipment: "Pull-up Bar",
            difficulty: "Intermediate",
            instructions: [
                "Hang from pull-up bar with overhand grip.",
                "Without swinging, raise legs up until parallel to floor (or toes to bar).",
                "Lower with control over 3 seconds."
            ],
            formCues: [
                "Curl pelvis upward to engage rectus abdominis, not just hip flexors."
            ],
            defaultSets: 3,
            defaultReps: 12
        ),
        ExerciseItem(
            id: "plank-hold",
            name: "Hardstyle Forearm Plank",
            primaryMuscle: .core,
            secondaryMuscles: [.shoulders, .glutes],
            equipment: "Bodyweight / Mat",
            difficulty: "Beginner",
            instructions: [
                "Rest on forearms and toes with elbows under shoulders.",
                "Squeeze glutes, quads, and pull forearms towards toes creating full tension.",
                "Hold for prescribed time with steady belly breathing."
            ],
            formCues: [
                "Do not let lower back sag or hips pike in the air."
            ],
            defaultSets: 3,
            defaultReps: 45 // seconds
        ),
        ExerciseItem(
            id: "barbell-hip-thrust",
            name: "Barbell Hip Thrust",
            primaryMuscle: .glutes,
            secondaryMuscles: [.legs],
            equipment: "Barbell & Bench",
            difficulty: "Intermediate",
            instructions: [
                "Sit on floor with upper back against bench and loaded barbell across hips.",
                "Plant feet flat on floor shoulder-width apart.",
                "Drive through heels to lift hips until thighs and torso form a straight line.",
                "Squeeze glutes hard at the top for 2 seconds, then lower smoothly."
            ],
            formCues: [
                "Keep chin tucked and ribs down at the top.",
                "Shins should be vertical at peak hip extension."
            ],
            defaultSets: 4,
            defaultReps: 10
        )
    ]
    
    public static func exercises(for muscle: MuscleGroup) -> [ExerciseItem] {
        allExercises.filter { $0.primaryMuscle == muscle || $0.secondaryMuscles.contains(muscle) }
    }
    
    public static func find(by id: String) -> ExerciseItem? {
        allExercises.first { $0.id == id }
    }
}

