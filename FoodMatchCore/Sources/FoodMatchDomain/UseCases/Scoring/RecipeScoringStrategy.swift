import Foundation

/// Cada implementación aporta UNA señal de negocio, normalizada a 0...1.
/// Nuevas señales = nuevo tipo conforme a este protocolo, sin tocar el resto (Open/Closed).
public protocol RecipeScoringStrategy: Sendable {
    var weight: Double { get }
    func score(for context: RecipeScoringContext) -> Double
    /// Explains this signal for the recipe, using the same rules as `score(for:)` (ADR 0009).
    func reasons(for context: RecipeScoringContext) -> [RankingReason]
}

extension RecipeScoringStrategy {
    /// Strategies without an explanation yet contribute no reasons.
    public func reasons(for context: RecipeScoringContext) -> [RankingReason] { [] }
}
