/// Penaliza recetas repetidas recientemente para fomentar variedad en las sugerencias.
struct VarietyScorer: RecipeScoringStrategy {
    let weight: Double
    let cooldownDays: Double

    func score(for context: RecipeScoringContext) -> Double {
        guard let lastSelectedAt = context.lastSelectedAt else { return 1.0 } // nunca cocinada
        let daysSince = context.now.timeIntervalSince(lastSelectedAt) / 86_400
        return min(max(daysSince / cooldownDays, 0), 1.0)
    }
}
