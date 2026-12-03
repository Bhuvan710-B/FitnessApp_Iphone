import SwiftUI

// MARK: - Ember Stages (Evolution 1 to 6)
public enum EmberStage: Int, CaseIterable, Identifiable, Codable {
    case spark = 1
    case ember = 2
    case flame = 3
    case blaze = 4
    case inferno = 5
    case starfire = 6
    
    public var id: Int { rawValue }
    
    public var title: String {
        switch self {
        case .spark: return "Spark"
        case .ember: return "Ember"
        case .flame: return "Flame"
        case .blaze: return "Blaze"
        case .inferno: return "Inferno"
        case .starfire: return "Starfire"
        }
    }
    
    public var dayRange: String {
        switch self {
        case .spark: return "Days 1–3"
        case .ember: return "Days 4–10"
        case .flame: return "Days 11–25"
        case .blaze: return "Days 26–45"
        case .inferno: return "Days 46–70"
        case .starfire: return "Days 71–100+"
        }
    }
    
    public var description: String {
        switch self {
        case .spark: return "A tiny floating light born from your very first movement."
        case .ember: return "A small glowing coal with a rising flame tip and curious eyes."
        case .flame: return "A confident flame spirit swaying with athletic rhythm."
        case .blaze: return "A tall, double-layered blazing aura with orbiting solar sparks."
        case .inferno: return "A swirling vortex of raw kinetic heat and power."
        case .starfire: return "A celestial white-gold entity crowned with a luminous halo."
        }
    }
    
    public var baseScale: CGFloat {
        switch self {
        case .spark: return 0.55
        case .ember: return 0.75
        case .flame: return 1.0
        case .blaze: return 1.15
        case .inferno: return 1.3
        case .starfire: return 1.45
        }
    }
    
    public var hasEyes: Bool {
        self != .spark
    }
}

// MARK: - Ember Moods
public enum EmberMood: String, CaseIterable, Identifiable, Codable {
    case energized = "Energized"
    case hydrated = "Hydrated"
    case thirsty = "Thirsty"
    case hungry = "Hungry"
    case sleepy = "Sleepy"
    case hyped = "Hyped"
    
    public var id: String { rawValue }
    
    public var icon: String {
        switch self {
        case .energized: return "bolt.fill"
        case .hydrated: return "drop.fill"
        case .thirsty: return "sun.max.fill"
        case .hungry: return "flame.fill"
        case .sleepy: return "moon.stars.fill"
        case .hyped: return "sparkles"
        }
    }
    
    public var coreColor: Color {
        switch self {
        case .energized: return Color(red: 1.0, green: 0.95, blue: 0.6) // Pure warm gold
        case .hydrated: return Color(red: 0.7, green: 0.98, blue: 1.0) // Aqua glow
        case .thirsty: return Color(red: 0.85, green: 0.6, blue: 0.3) // Muted copper
        case .hungry: return Color(red: 1.0, green: 0.75, blue: 0.35) // Uneven ember
        case .sleepy: return Color(red: 0.65, green: 0.7, blue: 0.85) // Dusky coal
        case .hyped: return Color(red: 1.0, green: 1.0, blue: 1.0) // White-hot
        }
    }
    
    public var midColor: Color {
        switch self {
        case .energized: return Color(red: 1.0, green: 0.45, blue: 0.05) // Bright orange
        case .hydrated: return Color(red: 0.1, green: 0.75, blue: 0.95) // Cyan edge
        case .thirsty: return Color(red: 0.65, green: 0.35, blue: 0.15) // Dry amber
        case .hungry: return Color(red: 0.95, green: 0.35, blue: 0.1) // Amber orange
        case .sleepy: return Color(red: 0.35, green: 0.4, blue: 0.55) // Blue-gray
        case .hyped: return Color(red: 1.0, green: 0.2, blue: 0.6) // Hot violet-magenta
        }
    }
    
    public var outerColor: Color {
        switch self {
        case .energized: return Color(red: 0.9, green: 0.1, blue: 0.3) // Deep crimson
        case .hydrated: return Color(red: 0.0, green: 0.4, blue: 0.8) // Deep ocean
        case .thirsty: return Color(red: 0.4, green: 0.15, blue: 0.1) // Dim dusky brown
        case .hungry: return Color(red: 0.75, green: 0.15, blue: 0.2) // Restless red
        case .sleepy: return Color(red: 0.2, green: 0.22, blue: 0.32) // Midnight slate
        case .hyped: return Color(red: 0.6, green: 0.1, blue: 0.9) // Ultraviolet
        }
    }
    
    public var flickerSpeed: Double {
        switch self {
        case .energized: return 3.2
        case .hydrated: return 2.0
        case .thirsty: return 1.2
        case .hungry: return 2.6
        case .sleepy: return 0.8
        case .hyped: return 5.5
        }
    }
    
    public var sparkSpawnRate: Double {
        switch self {
        case .energized: return 18
        case .hydrated: return 12
        case .thirsty: return 4
        case .hungry: return 10
        case .sleepy: return 2
        case .hyped: return 45
        }
    }
}

// MARK: - Ember Animation Event
public enum EmberAnimationEvent: String, CaseIterable, Identifiable {
    case idle = "Idle"
    case breathe = "Breathe"
    case lift = "Lift"
    case rest = "Rest"
    case celebrate = "Celebrate"
    case evolve = "Evolve"
    case sleep = "Sleep"
    
    public var id: String { rawValue }
    
    public var icon: String {
        switch self {
        case .idle: return "flame"
        case .breathe: return "wind"
        case .lift: return "figure.strengthtraining.traditional"
        case .rest: return "bed.double.fill"
        case .celebrate: return "sparkles"
        case .evolve: return "arrow.up.circle.fill"
        case .sleep: return "zzz"
        }
    }
}

