# Titan Fitness — Native iOS Fitness App with Dynamic Island Live Activities & Lava Fluid Animations

A 100% local, privacy-first iPhone fitness application designed for iOS 17+. Features real-time Dynamic Island Live Activities (including a signature fluid "lava wave" water hydration tracker and active workout rest countdowns), workout logging with sets/reps, smart muscle recovery recommendations, food/calorie tracking, and scheduled local notifications.

---

## 🌟 Key Features

### 1. Dynamic Island & Live Activities (ActivityKit & WidgetKit)
- **Fluid Lava Wave Animation**:
  - Multi-frequency sinusoidal wave rendering engine (`LiquidWaveCanvas` and `LavaWaveIslandShape`) with phase shifting and floating lava bubbles.
  - Interactive Dynamic Island expanded view with **1-tap `+250ml` and `+500ml` buttons** powered by iOS 17 `AppIntent` (no app opening required).
  - Compact Leading & Trailing modes for quick glanceable percentage and icon states.
  - Minimal mode when multiple Live Activities are running on iOS.
  - Dual themes: **Lava Magma** (vibrant warm glow) and **Pure Aqua** (electric blue/cyan).
- **Workout Rest Countdown in Island**:
  - Dynamic Island tracks your active workout: current exercise, set progress (e.g. Set 3 of 4), and live circular countdown rest timer.

### 2. Workout & Exercise Logger
- **Active Workout Mode**:
  - Live elapsed workout timer.
  - Exercise directory with 50+ built-in exercises across all major muscle groups.
  - Real-time set completion checkmarks with haptic feedback.
  - Auto-triggering rest timer that immediately synchronizes with Dynamic Island.
- **Workout History & Volume Tracking**:
  - Calculates total volume lifted (kg) and total completed sets.

### 3. Smart Muscle Recommendations
- **Anatomy & Recovery Guide**:
  - Covers Chest, Back, Shoulders, Legs, Biceps, Triceps, Core & Abs, and Glutes.
  - Smart Recovery Engine: analyzes recent workout sessions, calculates elapsed recovery time, and computes recovery percentages.
  - Recommends the freshest, fully-recovered muscle groups for today's session.
  - Form tips, primary/secondary muscles involved, and step-by-step instructions for every exercise.

### 4. Nutrition & Calorie Tracker
- **Macronutrient & Calorie Dashboard**:
  - Tracks Protein, Carbohydrates, and Fats with visual progress bars.
  - Daily calorie ring comparing consumed vs target calories.
  - Meal logger categorized by Breakfast, Lunch, Dinner, and Snacks with 1-tap presets (e.g. Protein Shake, Chicken & Rice, Greek Yogurt).

### 5. Local Notifications & Hydration Reminders
- **Custom Local Push Notifications**:
  - Automated repeating reminders (customizable interval, default 90m) to keep you hydrated.
  - Interactive notification actions (`💧 Drank 250ml` and `⏰ Remind in 15m`).
  - Zero external servers, 100% offline and private.

---

## 📁 Project Architecture

```
fitness/
├── FitnessApp.xcodeproj/               # Ready-to-open Xcode project
├── project.yml                         # XcodeGen specification (optional)
├── generate_project.py                 # Standalone script to regenerate Xcode project
│
├── FitnessApp/                         # Main iOS Application (SwiftUI & SwiftData)
│   ├── App/
│   │   ├── FitnessApp.swift            # Main app entrypoint with SwiftData container
│   │   └── MainTabView.swift           # Bottom tab navigation (Today, Workouts, Muscles, Hydration, Nutrition)
│   ├── Models/
│   │   ├── SharedActivityAttributes.swift # ActivityKit models shared with Widget extension
│   │   ├── MuscleGroup.swift           # Muscle definitions & recovery targets
│   │   ├── ExerciseCatalog.swift       # 50+ built-in exercises with guides
│   │   ├── SetRecord.swift             # SwiftData set model (weight, reps, status)
│   │   ├── ExerciseLog.swift           # SwiftData exercise log
│   │   ├── WorkoutSession.swift        # SwiftData workout session
│   │   ├── NutritionEntry.swift        # SwiftData meal & macro entry
│   │   ├── WaterEntry.swift            # SwiftData hydration log
│   │   └── UserProfile.swift           # SwiftData user settings & targets
│   ├── Features/
│   │   ├── Dashboard/
│   │   │   └── DashboardView.swift     # Rings summary, quick actions & dynamic island card
│   │   ├── Workout/
│   │   │   ├── ActiveWorkoutView.swift # Live session tracker & rest timer
│   │   │   ├── WorkoutListView.swift   # Workout history & volume stats
│   │   │   ├── ExercisePickerView.swift# Exercise selector with search & muscle filter
│   │   │   └── SetRowView.swift        # Interactive set row with checkmark
│   │   ├── Muscles/
│   │   │   ├── MuscleExplorerView.swift# Muscle anatomy & daily split suggestions
│   │   │   ├── MuscleDetailView.swift  # Recovery status & recommended exercises
│   │   │   └── MuscleRecommendationEngine.swift # Algorithm for muscle recovery
│   │   ├── Nutrition/
│   │   │   ├── NutritionDashboardView.swift # Calorie ring & macro bars
│   │   │   └── AddMealSheet.swift      # Quick food logger with presets
│   │   └── Hydration/
│   │       └── HydrationTrackerView.swift # Water tracker & Dynamic Island manager
│   ├── Services/
│   │   ├── LiveActivityManager.swift   # ActivityKit lifecycle controller
│   │   ├── NotificationManager.swift   # UNUserNotificationCenter alerts & actions
│   │   └── HapticFeedbackManager.swift # Sensory haptic triggers
│   ├── Components/
│   │   ├── LiquidWaveCanvas.swift      # Multi-frequency sinus wave physics
│   │   ├── LavaEffectView.swift        # Hero liquid glass bottle with lava bubbles
│   │   ├── ActivityRingsView.swift     # Apple Fitness-style concentric rings
│   │   └── GlassCardModifier.swift     # Frosted glass UI modifier
│   ├── Assets.xcassets/                # Colors & App Icon
│   └── Info.plist                      # NSSupportsLiveActivities = YES
│
└── FitnessWidgets/                     # WidgetKit & Dynamic Island Extension
    ├── FitnessWidgetsBundle.swift      # Widget bundle entrypoint
    ├── WaterActivityWidget.swift       # Dynamic Island Lava & Water real-time widget
    ├── WorkoutActivityWidget.swift     # Dynamic Island Workout Rest Timer widget
    ├── AppIntents/
    │   └── FitnessAppIntents.swift     # Interactive LogWaterIntent & CompleteSetIntent
    ├── Views/
    │   └── LavaWaveIslandView.swift    # Compact & expanded island wave view
    └── Info.plist                      # Widget extension configuration
```

---

## 🚀 How to Run in Xcode

1. Open `FitnessApp.xcodeproj` in **Xcode 15** or **Xcode 16**:
   ```bash
   open FitnessApp.xcodeproj
   ```
2. Select an iOS Simulator with Dynamic Island:
   - **iPhone 15 Pro**, **iPhone 15 Pro Max**, **iPhone 16 Pro**, or **iPhone 16 Pro Max**.
3. Press **Cmd + R** (Run).
4. On first launch:
   - Tap **"Enable"** on the notification banner to allow local push reminders.
   - Go to the **Hydration** tab or **Today** tab and tap **"Launch"** on the Dynamic Island banner.
   - Press **Shift + Cmd + H** (or swipe up to go Home) to see the Dynamic Island in action!
   - Long-press the Dynamic Island to expand it and tap **"+250 ml"** to see the liquid level rise with real-time fluid animations.

