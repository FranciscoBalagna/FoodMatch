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

    static func makeAddPantryItemUseCase(modelContainer: ModelContainer) -> AddPantryItemUseCase {
        let repositories = SwiftDataRepositories(modelContainer: modelContainer)
        return AddPantryItemUseCase(pantryRepository: repositories.pantry, ingredientRepository: repositories.ingredients)
    }

    static func makeListPantryItemsUseCase(modelContainer: ModelContainer) -> ListPantryItemsUseCase {
        let repositories = SwiftDataRepositories(modelContainer: modelContainer)
        return ListPantryItemsUseCase(pantryRepository: repositories.pantry, ingredientRepository: repositories.ingredients)
    }

    static func makeRemovePantryItemUseCase(modelContainer: ModelContainer) -> RemovePantryItemUseCase {
        RemovePantryItemUseCase(pantryRepository: SwiftDataRepositories(modelContainer: modelContainer).pantry)
    }

    static func makeUpdatePantryItemExpirationUseCase(modelContainer: ModelContainer) -> UpdatePantryItemExpirationUseCase {
        UpdatePantryItemExpirationUseCase(pantryRepository: SwiftDataRepositories(modelContainer: modelContainer).pantry)
    }

    static func makeMovePantryItemUseCase(modelContainer: ModelContainer) -> MovePantryItemUseCase {
        MovePantryItemUseCase(pantryRepository: SwiftDataRepositories(modelContainer: modelContainer).pantry)
    }

    static func makeRecordMealSelectionUseCase(modelContainer: ModelContainer) -> RecordMealSelectionUseCase {
        RecordMealSelectionUseCase(mealHistoryRepository: SwiftDataRepositories(modelContainer: modelContainer).mealHistory)
    }
}
