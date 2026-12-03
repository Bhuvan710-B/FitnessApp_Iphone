import Foundation
import SwiftUI

// MARK: - Ember Personality Tone (Rule G1: Never shame, always encouraging)
public enum PersonalityTone: String, Codable, CaseIterable, Identifiable {
    case encouraging = "Encouraging"
    case fiery = "Fiery"
    case stoic = "Stoic"
    case playful = "Playful"
    
    public var id: String { rawValue }
    
    public var subtitle: String {
        switch self {
        case .encouraging: return "Supportive, positive, and gentle guidance"
        case .fiery: return "High-energy sparks and gym excitement"
        case .stoic: return "Calm, steady, and focused on discipline"
        case .playful: return "Bubbly spirit with cheeky enthusiasm"
        }
    }
    
    // First time doing an exercise (Rule G2)
    public func settingGhostMessage(exerciseName: String) -> String {
        switch self {
        case .encouraging:
            return "Setting your ghost baseline. Make it your own!"
        case .fiery:
            return "Setting your ghost! Lay down a fiery marker!"
        case .stoic:
            return "Setting baseline. Pure focus on form."
        case .playful:
            return "Setting your ghost! Ghost Ember is watching closely!"
        }
    }
    
    // When behind the ghost (Rule G1: Short, encouraging, NEVER shame)
    public func behindMessage(repsDelta: Int, volumeDelta: Double) -> String {
        let absReps = abs(repsDelta)
        let absVol = Int(abs(volumeDelta))
        
        switch self {
        case .encouraging:
            if absReps > 0 {
                return "Ghost is \(absReps) rep\(absReps > 1 ? "s" : "") ahead. You've got this."
            } else {
                return "Ghost is +\(absVol) kg ahead. Stay with it, great effort."
            }
        case .fiery:
            if absReps > 0 {
                return "Ghost +\(absReps) rep\(absReps > 1 ? "s" : ""). Bring the heat on this next set!"
            } else {
                return "Ghost is up by \(absVol) kg. Dig deep and spark up!"
            }
        case .stoic:
            if absReps > 0 {
                return "Ghost +\(absReps) reps. Steady pace, focus on clean reps."
            } else {
                return "Ghost ahead by \(absVol) kg. Consistent work builds the foundation."
            }
        case .playful:
            if absReps > 0 {
                return "Ghost floated \(absReps) rep\(absReps > 1 ? "s" : "") ahead! Catch up together!"
            } else {
                return "Ghost has a tiny \(absVol) kg lead! Almost there!"
            }
        }
    }
    
    // When level with the ghost
    public func levelMessage() -> String {
        switch self {
        case .encouraging:
            return "Neck and neck with your past self! Beautiful consistency."
        case .fiery:
            return "Dead even with the ghost! Ready to take the lead?"
        case .stoic:
            return "Level with past self. Controlled and measured."
        case .playful:
            return "Side-by-side! Racing nose to nose!"
        }
    }
    
    // When ahead of the ghost
    public func aheadMessage(repsDelta: Int, volumeDelta: Double) -> String {
        let vol = Int(volumeDelta)
        switch self {
        case .encouraging:
            if repsDelta > 0 {
                return "You're \(repsDelta) rep\(repsDelta > 1 ? "s" : "") ahead! Outstanding work."
            } else {
                return "+\(vol) kg volume ahead! Beating your past self."
            }
        case .fiery:
            if repsDelta > 0 {
                return "Blazing! +\(repsDelta) reps ahead of the ghost!"
            } else {
                return "+\(vol) kg ahead! Ghost is getting left in the smoke!"
            }
        case .stoic:
            if repsDelta > 0 {
                return "+\(repsDelta) reps ahead. Demonstrating clear progression."
            } else {
                return "+\(vol) kg volume ahead. Measurable strength gain."
            }
        case .playful:
            if repsDelta > 0 {
                return "Woohoo! +\(repsDelta) reps ahead of Ghost Ember!"
            } else {
                return "Zooming ahead by +\(vol) kg! Ember is dancing!"
            }
        }
    }
    
    // Final Summary (End of workout/exercise)
    public func finalSummaryMessage(beatenSets: Int, totalSets: Int, volumeDeltaKg: Double) -> String {
        let vol = Int(abs(volumeDeltaKg))
        if volumeDeltaKg > 0 {
            switch self {
            case .encouraging:
                return "You beat your ghost by \(vol) kg total volume! You're stronger today."
            case .fiery:
                return "Ghost smoked by \(vol) kg total volume! What an absolute beast session!"
            case .stoic:
                return "Total volume +\(vol) kg over baseline. Progress compounded."
            case .playful:
                return "You won by \(vol) kg! Ghost Ember is clapping and spinning!"
            }
        } else if volumeDeltaKg == 0 {
            switch self {
            case .encouraging:
                return "Matched your past session rep-for-rep! Solid foundation."
            case .fiery:
                return "Tied with the ghost! Next time we take the crown!"
            case .stoic:
                return "Matched baseline volume exactly. Zero drop in performance."
            case .playful:
                return "A dead tie! High-fiving Ghost Ember at the finish line!"
            }
        } else {
            // Rule G1: NO red failure or guilt text, always encouraging
            switch self {
            case .encouraging:
                return "Close one. Ghost won by \(vol) kg, so next time you'll get it!"
            case .fiery:
                return "Ghost took this one by \(vol) kg. Fuel up, we come back hotter!"
            case .stoic:
                return "Ghost +\(vol) kg today. Honest effort logged, recovery begins."
            case .playful:
                return "Ghost was speedy by \(vol) kg today! Ready for a rematch soon!"
            }
        }
    }
}
