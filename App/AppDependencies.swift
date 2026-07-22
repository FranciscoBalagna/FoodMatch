import SwiftData

@MainActor
enum AppDependencies {
    static func makeRankRecipesUseCase(modelContainer: ModelContainer) -> RankRecipesUseCase {
        RankRecipesUseCase(
            recipeRepository: SwiftDataRecipeRepository(modelContainer: modelContainer),
            ingredientRepository: SwiftDataIngredientRepository(modelContainer: modelContainer),
            pantryRepository: SwiftDataPantryRepository(modelContainer: modelContainer),
            mealHistoryRepository: SwiftDataMealHistoryRepository(modelContainer: modelContainer)
        )
    }
}
