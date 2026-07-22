/// Pequeño empuje a recetas que permiten cocinar de más y congelar el resultado —
/// útil sobre todo cuando la receta ya está rescatando ingredientes urgentes.
struct FreezerFlexibilityScorer: RecipeScoringStrategy {
    let weight: Double
    func score(for context: RecipeScoringContext) -> Double {
        context.recipe.isFreezerFriendly ? 1.0 : 0.4
    }
}
