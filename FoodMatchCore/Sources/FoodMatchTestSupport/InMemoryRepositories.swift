import Foundation
import FoodMatchDomain

// Shared by the test targets of every module: in-memory repositories with no persistence.

public actor InMemoryRecipeRepository: RecipeRepository {
    public private(set) var recipes: [Recipe]

    public init(recipes: [Recipe] = []) {
        self.recipes = recipes
    }

    public func fetchAll() async throws -> [Recipe] { recipes }
    public func fetch(id: String) async throws -> Recipe? { recipes.first { $0.id == id } }

    public func upsert(_ recipe: Recipe) async throws {
        if let index = recipes.firstIndex(where: { $0.id == recipe.id }) {
            recipes[index] = recipe
        } else {
            recipes.append(recipe)
        }
    }
}

public actor InMemoryIngredientRepository: IngredientRepository {
    public private(set) var ingredients: [Ingredient]
    /// Pantry whose units `remove(id:archive:)` deletes. `nil` when a test does not need it.
    private let pantry: InMemoryPantryRepository?

    public init(ingredients: [Ingredient], pantry: InMemoryPantryRepository? = nil) {
        self.ingredients = ingredients
        self.pantry = pantry
    }

    public func fetchAll() async throws -> [Ingredient] { ingredients }
    public func fetch(byIds ids: [String]) async throws -> [Ingredient] { ingredients.filter { ids.contains($0.id) } }

    public func upsert(_ ingredient: Ingredient) async throws {
        if let index = ingredients.firstIndex(where: { $0.id == ingredient.id }) {
            ingredients[index] = ingredient
        } else {
            ingredients.append(ingredient)
        }
    }

    public func delete(id: String) async throws {
        ingredients.removeAll { $0.id == id }
    }

    public func remove(id: String, archive: Bool) async throws {
        await pantry?.removeUnits(ofIngredient: id)
        if archive {
            if let index = ingredients.firstIndex(where: { $0.id == id }) {
                ingredients[index] = ingredients[index].withArchived(true)
            }
        } else {
            ingredients.removeAll { $0.id == id }
        }
    }
}

public actor InMemoryPantryRepository: PantryRepository {
    public private(set) var state: PantryState

    public init(state: PantryState = .empty) {
        self.state = state
    }

    public func current() async throws -> PantryState { state }

    public func add(_ item: PantryItem) async throws {
        state.items.append(item)
    }

    public func update(_ item: PantryItem) async throws {
        let index = try index(of: item.id)
        state.items[index] = item
    }

    public func moveToFreezer(itemId: String) async throws {
        let index = try index(of: itemId)
        state.items[index].location = .freezer
    }

    public func moveToFridge(itemId: String, expiresAt: Date?) async throws {
        let index = try index(of: itemId)
        state.items[index].location = .fridge
        state.items[index].expiresAt = expiresAt
    }

    public func remove(itemId: String) async throws {
        state.items.removeAll { $0.id == itemId }
    }

    /// Used by `InMemoryIngredientRepository.remove(id:archive:)`.
    public func removeUnits(ofIngredient ingredientId: String) {
        state.items.removeAll { $0.ingredientId == ingredientId }
    }

    private func index(of itemId: String) throws -> Int {
        guard let index = state.items.firstIndex(where: { $0.id == itemId }) else {
            throw PantryError.itemNotFound(id: itemId)
        }
        return index
    }
}

public actor InMemoryMealHistoryRepository: MealHistoryRepository {
    public private(set) var entries: [MealHistoryEntry]

    public init(entries: [MealHistoryEntry] = []) {
        self.entries = entries
    }

    public func record(recipeId: String, at date: Date) async throws {
        entries.append(MealHistoryEntry(id: UUID().uuidString, recipeId: recipeId, selectedAt: date))
    }

    public func lastSelection(forRecipeId recipeId: String) async throws -> Date? {
        entries.filter { $0.recipeId == recipeId }.map(\.selectedAt).max()
    }

    public func entries(since date: Date) async throws -> [MealHistoryEntry] {
        entries.filter { $0.selectedAt >= date }
    }
}

public actor InMemoryOnboardingStateRepository: OnboardingStateRepository {
    public private(set) var seeded: Bool
    public private(set) var recipesSeeded: Bool

    public init(seeded: Bool = false, recipesSeeded: Bool = false) {
        self.seeded = seeded
        self.recipesSeeded = recipesSeeded
    }

    public func hasSeededCatalog() async -> Bool { seeded }
    public func markCatalogSeeded() async { seeded = true }
    public func hasSeededRecipes() async -> Bool { recipesSeeded }
    public func markRecipesSeeded() async { recipesSeeded = true }
}
