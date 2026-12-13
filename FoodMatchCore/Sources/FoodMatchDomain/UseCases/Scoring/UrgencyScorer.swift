import Foundation

/// Prioriza recetas que "rescatan" ingredientes activos a punto de caducar.
/// Solo los ingredientes de NEVERA generan urgencia: los congelados ya están a salvo.
public struct UrgencyScorer: RecipeScoringStrategy {
    public let weight: Double
    /// Con esta cantidad de días o menos, la urgencia es máxima (hoy o mañana).
    public let fullUrgencyDays: Int
    /// Con esta cantidad de días o más, no hay urgencia.
    public let noUrgencyDays: Int

    public init(weight: Double, fullUrgencyDays: Int = 1, noUrgencyDays: Int = 7) {
        self.weight = weight
        self.fullUrgencyDays = fullUrgencyDays
        self.noUrgencyDays = max(noUrgencyDays, fullUrgencyDays + 1)
    }

    /// Urgencia lineal entre `fullUrgencyDays` (1) y `noUrgencyDays` (0).
    func urgency(daysLeft: Int) -> Double {
        if daysLeft <= fullUrgencyDays { return 1 }
        if daysLeft >= noUrgencyDays { return 0 }
        return Double(noUrgencyDays - daysLeft) / Double(noUrgencyDays - fullUrgencyDays)
    }

    /// Sin fecha conocida se usa la volatilidad del ingrediente como estimación.
    private func fallbackUrgency(of ingredient: Ingredient) -> Double {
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

        let total = matchedActive.reduce(0) { partial, ingredient in
            if let expiresAt = context.fridgeExpirationByIngredientId[ingredient.id] {
                return partial + urgency(daysLeft: context.daysUntil(expiresAt))
            }
            return partial + fallbackUrgency(of: ingredient)
        }
        let maxPossible = Double(context.recipe.ingredientIds.count)
        return maxPossible > 0 ? min(total / maxPossible, 1.0) : 0
    }

    /// Fridge ingredients that add urgency: dated ones inside the window (closest first),
    /// then perishable ones with no date. Same thresholds as `score(for:)`.
    public func reasons(for context: RecipeScoringContext) -> [RankingReason] {
        let matchedActive = context.recipe.ingredientIds
            .compactMap { context.ingredientsById[$0] }
            .filter { context.activeIds.contains($0.id) }

        var dated: [(ingredient: Ingredient, daysLeft: Int)] = []
        var undatedPerishable: [Ingredient] = []
        for ingredient in matchedActive {
            if let expiresAt = context.fridgeExpirationByIngredientId[ingredient.id] {
                let daysLeft = context.daysUntil(expiresAt)
                if urgency(daysLeft: daysLeft) > 0 { dated.append((ingredient, daysLeft)) }
            } else if fallbackUrgency(of: ingredient) > 0 {
                undatedPerishable.append(ingredient)
            }
        }

        let expiring = dated
            .sorted { $0.daysLeft != $1.daysLeft ? $0.daysLeft < $1.daysLeft : $0.ingredient.id < $1.ingredient.id }
            .map { RankingReason.expiresSoon(ReasonIngredient($0.ingredient), daysLeft: $0.daysLeft) }
        return expiring + undatedPerishable.map { .usesPerishable(ReasonIngredient($0)) }
    }
}
