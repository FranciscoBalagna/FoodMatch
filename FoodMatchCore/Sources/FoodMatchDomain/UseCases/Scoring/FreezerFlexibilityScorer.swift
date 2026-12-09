import Foundation

/// Pequeño empuje a recetas que permiten cocinar de más y congelar el resultado —
/// útil sobre todo cuando la receta ya está rescatando ingredientes urgentes.
public struct FreezerFlexibilityScorer: RecipeScoringStrategy {
    public let weight: Double

    public init(weight: Double) {
        self.weight = weight
    }
    public func score(for context: RecipeScoringContext) -> Double {
        context.recipe.isFreezerFriendly ? 1.0 : 0.4
    }
}
