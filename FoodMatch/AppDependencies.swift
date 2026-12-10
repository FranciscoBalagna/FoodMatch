import Foundation
import SwiftUI
import SwiftData
import FoodMatchDomain
import FoodMatchData
import FoodMatchPresentation

/// Composition root (ADR 0008): created once at launch. It is the only place that wires concrete
/// repositories, the clock and the calendar into use cases and ViewModels.
@MainActor
final class AppDependencies {
    private let ingredients: any IngredientRepository
    private let recipes: any RecipeRepository
    private let pantry: any PantryRepository
    private let mealHistory: any MealHistoryRepository
    private let onboardingState: any OnboardingStateRepository
    private let now: @Sendable () -> Date
    private let calendar: Calendar

    init(
        ingredients: any IngredientRepository,
        recipes: any RecipeRepository,
        pantry: any PantryRepository,
        mealHistory: any MealHistoryRepository,
        onboardingState: any OnboardingStateRepository,
        now: @escaping @Sendable () -> Date,
        calendar: Calendar
    ) {
        self.ingredients = ingredients
        self.recipes = recipes
        self.pantry = pantry
        self.mealHistory = mealHistory
        self.onboardingState = onboardingState
        self.now = now
        self.calendar = calendar
    }

    /// Production wiring: one set of SwiftData repositories for the whole app, the real clock
    /// and a calendar that follows the user's time zone changes.
    convenience init(modelContainer: ModelContainer, onboardingState: any OnboardingStateRepository = UserDefaultsOnboardingStateRepository()) {
        let repositories = SwiftDataRepositories(modelContainer: modelContainer)
        self.init(
            ingredients: repositories.ingredients,
            recipes: repositories.recipes,
            pantry: repositories.pantry,
            mealHistory: repositories.mealHistory,
            onboardingState: onboardingState,
            now: { .now },
            calendar: .autoupdatingCurrent
        )
    }

    /// For SwiftUI previews: an empty in-memory store, never the real one.
    static func preview() -> AppDependencies {
        do {
            return AppDependencies(
                modelContainer: try FoodMatchPersistence.makeContainer(inMemory: true),
                onboardingState: UserDefaultsOnboardingStateRepository(suiteName: "preview.\(UUID().uuidString)")
            )
        } catch {
            fatalError("Could not create the preview ModelContainer: \(error)")
        }
    }

    // MARK: - Use cases

    func makeRankRecipesUseCase() -> RankRecipesUseCase {
        RankRecipesUseCase(
            recipeRepository: recipes,
            ingredientRepository: ingredients,
            pantryRepository: pantry,
            mealHistoryRepository: mealHistory,
            now: now,
            calendar: calendar
        )
    }

    func makeRecordMealSelectionUseCase() -> RecordMealSelectionUseCase {
        RecordMealSelectionUseCase(mealHistoryRepository: mealHistory)
    }

    func makeAddPantryItemUseCase() -> AddPantryItemUseCase {
        AddPantryItemUseCase(pantryRepository: pantry, ingredientRepository: ingredients, now: now, calendar: calendar)
    }

    func makeListPantryItemsUseCase() -> ListPantryItemsUseCase {
        ListPantryItemsUseCase(pantryRepository: pantry, ingredientRepository: ingredients, now: now, calendar: calendar)
    }

    func makeRemovePantryItemUseCase() -> RemovePantryItemUseCase {
        RemovePantryItemUseCase(pantryRepository: pantry)
    }

    func makeUpdatePantryItemExpirationUseCase() -> UpdatePantryItemExpirationUseCase {
        UpdatePantryItemExpirationUseCase(pantryRepository: pantry)
    }

    func makeMovePantryItemUseCase() -> MovePantryItemUseCase {
        MovePantryItemUseCase(pantryRepository: pantry)
    }

    func makeSeedStarterCatalogUseCase() -> SeedStarterCatalogUseCase {
        SeedStarterCatalogUseCase(ingredientRepository: ingredients, onboardingState: onboardingState)
    }

    func makeSeedStarterRecipesUseCase() -> SeedStarterRecipesUseCase {
        SeedStarterRecipesUseCase(recipeRepository: recipes, ingredientRepository: ingredients, onboardingState: onboardingState)
    }

    /// Loads the starter catalogue and then the sample recipes on the first launch (recipes need the catalogue).
    /// A failure is not fatal: the user can still create ingredients from the add sheet, and the next launch tries again.
    func seedStarterContentIfNeeded() async {
        _ = try? await makeSeedStarterCatalogUseCase().execute()
        _ = try? await makeSeedStarterRecipesUseCase().execute()
    }

    func makeCreateIngredientUseCase() -> CreateIngredientUseCase {
        CreateIngredientUseCase(ingredientRepository: ingredients)
    }

    func makeDeleteIngredientUseCase() -> DeleteIngredientUseCase {
        DeleteIngredientUseCase(ingredientRepository: ingredients, recipeRepository: recipes, pantryRepository: pantry)
    }

    // MARK: - ViewModels

    func makeTodayViewModel() -> TodayViewModel {
        TodayViewModel(
            rankRecipes: makeRankRecipesUseCase(),
            recordMealSelection: makeRecordMealSelectionUseCase(),
            now: now
        )
    }

    func makePantryViewModel() -> PantryViewModel {
        PantryViewModel(
            listItems: makeListPantryItemsUseCase(),
            removeItem: makeRemovePantryItemUseCase(),
            updateExpiration: makeUpdatePantryItemExpirationUseCase(),
            moveItem: makeMovePantryItemUseCase(),
            now: now,
            calendar: calendar
        )
    }

    func makeAddPantryItemViewModel() -> AddPantryItemViewModel {
        AddPantryItemViewModel(
            ingredients: ingredients,
            addItem: makeAddPantryItemUseCase(),
            createIngredient: makeCreateIngredientUseCase(),
            now: now,
            calendar: calendar
        )
    }
}

extension EnvironmentValues {
    /// Lets deeper screens (sheets, detail views) build their own ViewModels.
    /// `nil` only if a view is used outside `RootView` without injecting it.
    @Entry var dependencies: AppDependencies? = nil
}
