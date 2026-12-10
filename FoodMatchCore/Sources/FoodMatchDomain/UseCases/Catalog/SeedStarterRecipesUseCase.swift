import Foundation

/// Carga las recetas de ejemplo una sola vez y solo si no hay ninguna receta (RECETAS-INICIALES.md).
/// Debe ejecutarse después de cargar el catálogo inicial: una receta cuyo ingrediente ya no existe en el catálogo
/// (porque el usuario lo borró) no se carga, para no dejar ids huérfanos.
public struct SeedStarterRecipesUseCase: Sendable {
    private let recipeRepository: any RecipeRepository
    private let ingredientRepository: any IngredientRepository
    private let onboardingState: any OnboardingStateRepository
    private let recipes: [Recipe]

    public init(
        recipeRepository: any RecipeRepository,
        ingredientRepository: any IngredientRepository,
        onboardingState: any OnboardingStateRepository,
        recipes: [Recipe] = StarterRecipes.recipes
    ) {
        self.recipeRepository = recipeRepository
        self.ingredientRepository = ingredientRepository
        self.onboardingState = onboardingState
        self.recipes = recipes
    }

    /// - Returns: cuántas recetas ha cargado en esta llamada.
    @discardableResult
    public func execute() async throws -> Int {
        guard await !onboardingState.hasSeededRecipes() else { return 0 }

        // Quien ya tiene recetas propias no recibe los ejemplos encima.
        guard try await recipeRepository.fetchAll().isEmpty else {
            await onboardingState.markRecipesSeeded()
            return 0
        }

        let knownIds = Set(try await ingredientRepository.fetchAll().map(\.id))
        let seedable = recipes.filter { $0.ingredientIds.allSatisfy(knownIds.contains) }
        for recipe in seedable {
            try await recipeRepository.upsert(recipe)
        }
        await onboardingState.markRecipesSeeded()
        return seedable.count
    }
}
