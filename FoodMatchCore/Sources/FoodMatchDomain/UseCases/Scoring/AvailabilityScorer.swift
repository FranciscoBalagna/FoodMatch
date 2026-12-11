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

    /// What has to be thawed first (TOMORROW only) and whether anything is missing.
    public func reasons(for context: RecipeScoringContext) -> [RankingReason] {
        let ids = context.recipe.ingredientIds
        let toThaw = ids
            .filter { context.availableIds.contains($0) && !context.activeIds.contains($0) }
            .compactMap { context.ingredientsById[$0].map(ReasonIngredient.init) }
        let missingIds = ids.filter { !context.availableIds.contains($0) }
        let missingNamed = missingIds.compactMap { context.ingredientsById[$0].map(ReasonIngredient.init) }

        var reasons: [RankingReason] = []
        if !toThaw.isEmpty { reasons.append(.needsThawing(toThaw)) }
        reasons.append(missingIds.isEmpty
            ? .allIngredientsAvailable
            : .missingIngredients(named: missingNamed, count: missingIds.count))
        return reasons
    }
}
