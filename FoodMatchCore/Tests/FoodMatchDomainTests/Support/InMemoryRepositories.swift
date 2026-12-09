import Foundation
@testable import FoodMatchDomain

struct InMemoryRecipeRepository: RecipeRepository {
    var recipes: [Recipe]
    func fetchAll() async throws -> [Recipe] { recipes }
    func fetch(id: String) async throws -> Recipe? { recipes.first { $0.id == id } }
    func upsert(_ recipe: Recipe) async throws {}
}

struct InMemoryIngredientRepository: IngredientRepository {
    var ingredients: [Ingredient]
    func fetchAll() async throws -> [Ingredient] { ingredients }
    func fetch(byIds ids: [String]) async throws -> [Ingredient] { ingredients.filter { ids.contains($0.id) } }
    func upsert(_ ingredient: Ingredient) async throws {}
    func delete(id: String) async throws {}
}

struct InMemoryPantryRepository: PantryRepository {
    var state: PantryState
    func current() async throws -> PantryState { state }
    func update(_ state: PantryState) async throws {}
    func moveToFreezer(ingredientId: String) async throws {}
    func moveToActive(ingredientId: String) async throws {}
    func remove(ingredientId: String) async throws {}
}

actor InMemoryMealHistoryRepository: MealHistoryRepository {
    private(set) var entries: [MealHistoryEntry]

    init(entries: [MealHistoryEntry] = []) {
        self.entries = entries
    }

    func record(recipeId: String, at date: Date) async throws {
        entries.append(MealHistoryEntry(id: UUID().uuidString, recipeId: recipeId, selectedAt: date))
    }

    func lastSelection(forRecipeId recipeId: String) async throws -> Date? {
        entries.filter { $0.recipeId == recipeId }.map(\.selectedAt).max()
    }

    func entries(since date: Date) async throws -> [MealHistoryEntry] {
        entries.filter { $0.selectedAt >= date }
    }
}
