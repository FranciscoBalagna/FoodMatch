import Foundation
import Testing
@testable import FoodMatchDomain
import FoodMatchTestSupport

@Suite("DeleteIngredientUseCase")
struct DeleteIngredientUseCaseTests {
    private func makeSUT(recipes: [Recipe], pantry: PantryState)
        -> (DeleteIngredientUseCase, InMemoryIngredientRepository, InMemoryPantryRepository) {
        let pantryRepository = InMemoryPantryRepository(state: pantry)
        let ingredients = InMemoryIngredientRepository(ingredients: Fixtures.allIngredients, pantry: pantryRepository)
        let sut = DeleteIngredientUseCase(
            ingredientRepository: ingredients,
            recipeRepository: InMemoryRecipeRepository(recipes: recipes)
        )
        return (sut, ingredients, pantryRepository)
    }

    @Test("An ingredient no recipe uses is deleted, together with its pantry units")
    func deletesUnused() async throws {
        let (sut, ingredients, pantry) = makeSUT(
            recipes: [Fixtures.recipe("pasta", ["pasta"])],
            pantry: PantryState(items: [
                Fixtures.item("eggs", id: "eggs-1"), Fixtures.item("eggs", .freezer, id: "eggs-2"), Fixtures.item("pasta")
            ])
        )

        let result = try await sut.execute(ingredientId: "eggs")

        #expect(result == .deleted)
        #expect(try await ingredients.fetch(byIds: ["eggs"]).isEmpty)
        #expect(try await pantry.current().items.map(\.ingredientId) == ["pasta"])
    }

    @Test("An ingredient used by recipes is archived: recipes keep it, the pantry drops it")
    func archivesUsed() async throws {
        let (sut, ingredients, pantry) = makeSUT(
            recipes: [Fixtures.recipe("salad", ["spinach"]), Fixtures.recipe("omelette", ["spinach", "eggs"])],
            pantry: PantryState(items: [Fixtures.item("spinach")])
        )

        let result = try await sut.execute(ingredientId: "spinach")

        #expect(result == .archived(recipeCount: 2))
        let archived = try #require(try await ingredients.fetch(byIds: ["spinach"]).first)
        #expect(archived.isArchived)
        #expect(archived.name == Fixtures.spinach.name)
        #expect(try await pantry.current().items.isEmpty)
    }

    @Test("Deleting an unknown ingredient fails and changes nothing")
    func unknownIngredient() async throws {
        let (sut, ingredients, pantry) = makeSUT(recipes: [], pantry: PantryState(items: [Fixtures.item("pasta")]))

        await #expect(throws: IngredientError.notFound(id: "ghost")) {
            try await sut.execute(ingredientId: "ghost")
        }
        #expect(try await ingredients.fetchAll().count == Fixtures.allIngredients.count)
        #expect(try await pantry.current().items.count == 1)
    }

    @Test("If the removal fails, the pantry and the catalogue are left exactly as they were")
    func failureChangesNothing() async throws {
        let pantry = InMemoryPantryRepository(state: PantryState(items: [Fixtures.item("eggs")]))
        let ingredients = FailingRemovalIngredientRepository(ingredients: Fixtures.allIngredients)
        let sut = DeleteIngredientUseCase(
            ingredientRepository: ingredients,
            recipeRepository: InMemoryRecipeRepository(recipes: [])
        )

        await #expect(throws: RemovalFailed.self) {
            try await sut.execute(ingredientId: "eggs")
        }
        #expect(try await ingredients.fetchAll().count == Fixtures.allIngredients.count)
        #expect(try await pantry.current().items.map(\.ingredientId) == ["eggs"])
    }

    @Test("An archived ingredient no longer counts as available in the ranking")
    func archivedIsMissingInRanking() async throws {
        let recipes = [Fixtures.recipe("salad", ["spinach"])]
        let (sut, _, _) = makeSUT(recipes: recipes, pantry: PantryState(items: [Fixtures.item("spinach")]))
        try await sut.execute(ingredientId: "spinach")

        // The pantry unit is gone, so the recipe is still listed but with spinach missing.
        let ranking = try await Fixtures.useCase(recipes: recipes, pantry: .empty).execute(filters: Fixtures.filters())
        #expect(ranking.first?.missingIngredientIds == ["spinach"])
    }
}

private struct RemovalFailed: Error {}

/// Reads like the in-memory repository but its single write fails, as a broken save would.
private actor FailingRemovalIngredientRepository: IngredientRepository {
    private let ingredients: [Ingredient]
    init(ingredients: [Ingredient]) { self.ingredients = ingredients }

    func fetchAll() async throws -> [Ingredient] { ingredients }
    func fetch(byIds ids: [String]) async throws -> [Ingredient] { ingredients.filter { ids.contains($0.id) } }
    func upsert(_ ingredient: Ingredient) async throws { throw RemovalFailed() }
    func delete(id: String) async throws { throw RemovalFailed() }
    func remove(id: String, archive: Bool) async throws { throw RemovalFailed() }
}
