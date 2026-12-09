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

actor InMemoryPantryRepository: PantryRepository {
    private(set) var state: PantryState

    init(state: PantryState = .empty) {
        self.state = state
    }

    func current() async throws -> PantryState { state }

    func add(_ item: PantryItem) async throws {
        state.items.append(item)
    }

    func update(_ item: PantryItem) async throws {
        let index = try index(of: item.id)
        state.items[index] = item
    }

    func moveToFreezer(itemId: String) async throws {
        let index = try index(of: itemId)
        state.items[index].location = .freezer
    }

    func moveToFridge(itemId: String, expiresAt: Date?) async throws {
        let index = try index(of: itemId)
        state.items[index].location = .fridge
        state.items[index].expiresAt = expiresAt
    }

    func remove(itemId: String) async throws {
        state.items.removeAll { $0.id == itemId }
    }

    private func index(of itemId: String) throws -> Int {
        guard let index = state.items.firstIndex(where: { $0.id == itemId }) else {
            throw PantryError.itemNotFound(id: itemId)
        }
        return index
    }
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
