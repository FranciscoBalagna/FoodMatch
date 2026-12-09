import Foundation

/// Decide QUÉ estrategias entran en juego según el modo. Aislar esta decisión aquí
/// (y no dentro del use case) es lo que permite testear cravingMode de forma aislada.
public protocol RecipeScoringStrategyProvider: Sendable {
    func strategies(cravingMode: Bool) -> [any RecipeScoringStrategy]
}

public struct DefaultRecipeScoringStrategyProvider: RecipeScoringStrategyProvider {
    public init() {}

    public func strategies(cravingMode: Bool) -> [any RecipeScoringStrategy] {
        if cravingMode {
            // "Ignora despensa": fuera disponibilidad Y urgencia (ambas son señales de nevera).
            return [
                VarietyScorer(weight: 0.7, cooldownDays: 10),
                FreezerFlexibilityScorer(weight: 0.3)
            ]
        }
        return [
            AvailabilityScorer(weight: 0.40),
            UrgencyScorer(weight: 0.30),
            VarietyScorer(weight: 0.20, cooldownDays: 10),
            FreezerFlexibilityScorer(weight: 0.10)
        ]
    }
}
