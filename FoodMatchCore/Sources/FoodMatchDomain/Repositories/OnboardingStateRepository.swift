import Foundation

/// Hechos de primera ejecución que no son datos del usuario (p. ej. si ya se cargó el catálogo inicial).
public protocol OnboardingStateRepository: Sendable {
    func hasSeededCatalog() async -> Bool
    func markCatalogSeeded() async
    func hasSeededRecipes() async -> Bool
    func markRecipesSeeded() async
}
