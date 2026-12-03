import Foundation
import SwiftUI

public enum MuscleGroup: String, Codable, CaseIterable, Identifiable {
    case chest = "Chest"
    case back = "Back"
    case shoulders = "Shoulders"
    case biceps = "Biceps"
    case triceps = "Triceps"
    case legs = "Legs"
    case core = "Core & Abs"
    case glutes = "Glutes"
    
    public var id: String { rawValue }
    
    public var systemImage: String {
        switch self {
        case .chest: return "shield.fill"
        case .back: return "figure.strengthtraining.traditional"
        case .shoulders: return "arrow.up.left.and.arrow.down.right"
        case .biceps: return "figure.arms.open"
        case .triceps: return "bolt.arm.fill"
        case .legs: return "figure.run"
        case .core: return "cross.fill"
        case .glutes: return "figure.cooldown"
        }
    }
    
    public var tintColor: Color {
        switch self {
        case .chest: return .red
        case .back: return .blue
        case .shoulders: return .orange
        case .biceps: return .purple
        case .triceps: return .indigo
        case .legs: return .green
        case .core: return .yellow
        case .glutes: return .pink
        }
    }
    
    public var anatomicalDescription: String {
        switch self {
        case .chest:
            return "Pectoralis Major & Minor. Essential for pushing movements and upper-body mass."
        case .back:
            return "Latissimus Dorsi, Rhomboids, Trapezius & Erector Spinae. Powers pulling and posture."
        case .shoulders:
            return "Anterior, Lateral, and Posterior Deltoids. Creates upper body width and overhead pressing power."
        case .biceps:
            return "Biceps Brachii & Brachialis. Responsible for elbow flexion and arm curls."
        case .triceps:
            return "Long, Lateral, and Medial heads. Comprises 60% of upper arm mass for pushing lockouts."
        case .legs:
            return "Quadriceps, Hamstrings & Calves. The foundation of athletic lower-body power."
        case .core:
            return "Rectus Abdominis, Obliques & Transverse Abdominis. Trunk stability and rotational power."
        case .glutes:
            return "Gluteus Maximus, Medius & Minimus. The largest muscle group driving hip extension."
        }
    }
    
    public var recommendedRecoveryHours: Int {
        switch self {
        case .legs, .back: return 72 // Large compound muscle groups
        case .chest, .glutes: return 48
        case .shoulders: return 48
        case .biceps, .triceps, .core: return 36 // Smaller recovery window
        }
    }
}

