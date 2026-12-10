import Foundation

/// Carga el catálogo inicial una sola vez: en el primer arranque y solo si el catálogo está vacío.
/// Si el usuario borra o edita ingredientes después, no vuelven a aparecer (CATALOGO-INICIAL.md).
public struct SeedStarterCatalogUseCase: Sendable {
    private let ingredientRepository: any IngredientRepository
    private let onboardingState: any OnboardingStateRepository
    private let catalog: [Ingredient]

    public init(
        ingredientRepository: any IngredientRepository,
        onboardingState: any OnboardingStateRepository,
        catalog: [Ingredient] = StarterCatalog.ingredients
    ) {
        self.ingredientRepository = ingredientRepository
        self.onboardingState = onboardingState
        self.catalog = catalog
    }

    /// - Returns: `true` si ha cargado el catálogo en esta llamada.
    @discardableResult
    public func execute() async throws -> Bool {
        guard await !onboardingState.hasSeededCatalog() else { return false }
        // Quien ya tenía ingredientes (p. ej. creados antes de esta versión) no recibe el catálogo encima.
        if try await ingredientRepository.fetchAll().isEmpty {
            for ingredient in catalog {
                try await ingredientRepository.upsert(ingredient)
            }
            await onboardingState.markCatalogSeeded()
            return true
        }
        await onboardingState.markCatalogSeeded()
        return false
    }
}
