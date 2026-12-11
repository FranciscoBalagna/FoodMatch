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
    // Its reasons (what is missing, what to thaw) come from RankRecipesUseCase, so they also show
    // in craving mode, where this strategy does not take part (ADR 0011).
}
