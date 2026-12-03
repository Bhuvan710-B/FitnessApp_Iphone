import Foundation
import SwiftUI

@MainActor
public final class EmberReactionService: ObservableObject {
    public static let shared = EmberReactionService()
    
    @Published public private(set) var latestReaction: String = "Ember is watching over your journey!"
    @Published public private(set) var latestReactionMood: EmberMood = .energized
    
    private init() {}
    
    public func reactToWater(amountMl: Int, totalToday: Int, target: Int, tone: PersonalityTone) -> String {
        let isGoal = totalToday >= target
        let reaction: String
        
        if isGoal {
            switch tone {
            case .fiery: reaction = "GOAL SMASHED! 100% hydration locked in! Ember is overflowing with power! 🌊⚡️"
            case .stoic: reaction = "Hydration target fulfilled. Your body is optimized for performance."
            case .playful: reaction = "Yay! We hit our water goal for today! My flame feels so cool and bouncy 💧"
            case .encouraging: reaction = "Daily water goal reached! Ember is glowing bright and proud of you! 🌟"
            }
            latestReactionMood = .hydrated
        } else {
            switch tone {
            case .fiery: reaction = "GULP! +\(amountMl)ml down! Droplet spark ignited! Keep chugging! 💧"
            case .stoic: reaction = "+\(amountMl)ml logged. Cellular equilibrium restored."
            case .playful: reaction = "Glug glug! +\(amountMl)ml sip! Feeling sparky and fresh!"
            case .encouraging: reaction = "+\(amountMl)ml logged! Ember feels refreshed and hydrated 💧"
            }
            latestReactionMood = .hydrated
        }
        
        self.latestReaction = reaction
        return reaction
    }
    
    public func reactToMeal(name: String, protein: Double, calories: Int, tone: PersonalityTone) -> String {
        let isHighProtein = protein >= 30.0
        let reaction: String
        
        if isHighProtein {
            switch tone {
            case .fiery: reaction = "MASSIVE PROTEIN HIT! +\(Int(protein))g! Ember's flame turned blue-hot! 💪🔥"
            case .stoic: reaction = "+\(Int(protein))g protein absorbed. Amino acids dispatched for cellular repair."
            case .playful: reaction = "Nom nom! +\(Int(protein))g protein! Ember is flexing tiny flame muscles!"
            case .encouraging: reaction = "Great choice! +\(Int(protein))g protein is fueling optimal recovery and strength 🌟"
            }
            latestReactionMood = .hyped
        } else {
            switch tone {
            case .fiery: reaction = "FUEL IN THE TANK! \(calories) kcal ready to burn! Let's get it!"
            case .stoic: reaction = "\(calories) kcal recorded. Energy stores replenished."
            case .playful: reaction = "Yum! \(calories) kcal in the belly! Ready for fun adventures!"
            case .encouraging: reaction = "Fuel replenished! Flame glowing steady with \(calories) kcal."
            }
            latestReactionMood = .energized
        }
        
        self.latestReaction = reaction
        return reaction
    }
}
