import Foundation

/// Cada implementación aporta UNA señal de negocio, normalizada a 0...1.
/// Nuevas señales = nuevo tipo conforme a este protocolo, sin tocar el resto (Open/Closed).
public protocol RecipeScoringStrategy: Sendable {
    var weight: Double { get }
    func score(for context: RecipeScoringContext) -> Double
}
