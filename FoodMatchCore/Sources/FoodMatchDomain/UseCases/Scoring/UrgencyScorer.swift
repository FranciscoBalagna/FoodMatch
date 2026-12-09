import Foundation

/// Prioriza recetas que "rescatan" ingredientes activos a punto de caducar.
/// Solo los ingredientes de NEVERA generan urgencia: los congelados ya están a salvo.
public struct UrgencyScorer: RecipeScoringStrategy {
    public let weight: Double

    public init(weight: Double) {
        self.weight = weight
    }

    private func urgency(of ingredient: Ingredient) -> Double {
        switch (ingredient.expirationType, ingredient.isFreezerFriendly) {
        case (.high, false): return 1.0  // "úsalo o piérdelo": no hay red de seguridad
        case (.high, true):  return 0.6  // podría congelarse, pero mejor consumirlo fresco
        case (.durable, _):  return 0.0  // sin presión temporal
        }
    }

    public func score(for context: RecipeScoringContext) -> Double {
        let matchedActive = context.recipe.ingredientIds
            .compactMap { context.ingredientsById[$0] }
            .filter { context.activeIds.contains($0.id) }
        guard !matchedActive.isEmpty else { return 0 }

        let total = matchedActive.reduce(0) { $0 + urgency(of: $1) }
        let maxPossible = Double(context.recipe.ingredientIds.count)
        return maxPossible > 0 ? min(total / maxPossible, 1.0) : 0
    }
}
