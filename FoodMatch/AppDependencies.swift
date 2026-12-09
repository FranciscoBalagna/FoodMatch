import SwiftData
import FoodMatchDomain
import FoodMatchData

/// Composition root: el único sitio donde se conectan las implementaciones concretas con los casos de uso.
@MainActor
enum AppDependencies {
    static func makeRankRecipesUseCase(modelContainer: ModelContainer) -> RankRecipesUseCase {
        let repositories = SwiftDataRepositories(modelContainer: modelContainer)
        return RankRecipesUseCase(
            recipeRepository: repositories.recipes,
            ingredientRepository: repositories.ingredients,
            pantryRepository: repositories.pantry,
            mealHistoryRepository: repositories.mealHistory
        )
    }

    static func makeRecordMealSelectionUseCase(modelContainer: ModelContainer) -> RecordMealSelectionUseCase {
        RecordMealSelectionUseCase(mealHistoryRepository: SwiftDataRepositories(modelContainer: modelContainer).mealHistory)
    }
}
