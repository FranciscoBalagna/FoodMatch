import Foundation

/// Prioriza recetas que ya se pueden preparar con lo que hay en casa.
public struct AvailabilityScorer: RecipeScoringStrategy {
    public let weight: Double

    public init(weight: Double) {
        self.weight = weight
    }
    public func score(for context: RecipeScoringContext) -> Double {
        context.matchPercentage
    }
}
