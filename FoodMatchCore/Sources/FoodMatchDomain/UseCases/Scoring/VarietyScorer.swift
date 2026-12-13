import Foundation

/// Penaliza recetas repetidas recientemente para fomentar variedad en las sugerencias.
public struct VarietyScorer: RecipeScoringStrategy {
    public let weight: Double
    public let cooldownDays: Double

    public init(weight: Double, cooldownDays: Double) {
        self.weight = weight
        self.cooldownDays = cooldownDays
    }

    public func score(for context: RecipeScoringContext) -> Double {
        guard let lastSelectedAt = context.lastSelectedAt else { return 1.0 } // nunca cocinada
        let daysSince = context.now.timeIntervalSince(lastSelectedAt) / 86_400
        return min(max(daysSince / cooldownDays, 0), 1.0)
    }

    /// Recent means inside the cooldown, the same window that lowers the score.
    /// The number shown is in calendar days, which is how the user thinks about "yesterday".
    public func reasons(for context: RecipeScoringContext) -> [RankingReason] {
        guard let lastSelectedAt = context.lastSelectedAt else { return [.notCookedRecently(daysAgo: nil)] }
        let calendarDaysAgo = max(-context.daysUntil(lastSelectedAt), 0)
        let elapsedDays = context.now.timeIntervalSince(lastSelectedAt) / 86_400
        return elapsedDays >= cooldownDays
            ? [.notCookedRecently(daysAgo: calendarDaysAgo)]
            : [.cookedRecently(daysAgo: calendarDaysAgo)]
    }
}
