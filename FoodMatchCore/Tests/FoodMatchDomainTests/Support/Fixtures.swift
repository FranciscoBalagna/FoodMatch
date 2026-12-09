import Foundation
@testable import FoodMatchDomain

/// Fecha fija para que ningún test dependa del reloj real.
let referenceDate = Date(timeIntervalSince1970: 1_765_000_000)

func daysAgo(_ days: Double) -> Date {
    referenceDate.addingTimeInterval(-days * 86_400)
}

enum Fixtures {
    static let spinach = Ingredient(id: "spinach", name: "Spinach", category: "vegetables", expirationType: .high, isFreezerFriendly: false)
    static let chicken = Ingredient(id: "chicken", name: "Chicken", category: "meat", expirationType: .high, isFreezerFriendly: true)
    static let pasta = Ingredient(id: "pasta", name: "Pasta", category: "dry", expirationType: .durable, isFreezerFriendly: false)
    static let tomatoSauce = Ingredient(id: "tomato-sauce", name: "Tomato sauce", category: "canned", expirationType: .durable, isFreezerFriendly: false)
    static let rice = Ingredient(id: "rice", name: "Rice", category: "dry", expirationType: .durable, isFreezerFriendly: false)
    static let eggs = Ingredient(id: "eggs", name: "Eggs", category: "dairy", expirationType: .high, isFreezerFriendly: false)

    static let allIngredients = [spinach, chicken, pasta, tomatoSauce, rice, eggs]

    static func recipe(_ id: String, _ ingredientIds: [String], laziness: Int = 1, freezer: Bool = false) -> Recipe {
        Recipe(id: id, name: id, ingredientIds: ingredientIds, category: "main", lazinessLevel: laziness, isFreezerFriendly: freezer)
    }

    static func pantry(active: [String] = [], frozen: [String] = []) -> PantryState {
        PantryState(activeIngredientIds: active, frozenIngredientIds: frozen, lastUpdated: referenceDate)
    }

    static func useCase(
        recipes: [Recipe],
        pantry: PantryState,
        history: [MealHistoryEntry] = [],
        ingredients: [Ingredient] = allIngredients
    ) -> RankRecipesUseCase {
        RankRecipesUseCase(
            recipeRepository: InMemoryRecipeRepository(recipes: recipes),
            ingredientRepository: InMemoryIngredientRepository(ingredients: ingredients),
            pantryRepository: InMemoryPantryRepository(state: pantry),
            mealHistoryRepository: InMemoryMealHistoryRepository(entries: history),
            now: { referenceDate }
        )
    }

    static func filters(laziness: Int = 5, timing: TimingPreference = .now, craving: Bool = false) -> UserFilters {
        UserFilters(lazinessLevel: laziness, timingPreference: timing, cravingMode: craving)
    }
}
