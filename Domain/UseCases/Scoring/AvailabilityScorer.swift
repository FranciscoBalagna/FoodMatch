/// Prioriza recetas que ya se pueden preparar con lo que hay en casa.
struct AvailabilityScorer: RecipeScoringStrategy {
    let weight: Double
    func score(for context: RecipeScoringContext) -> Double {
        context.matchPercentage
    }
}
