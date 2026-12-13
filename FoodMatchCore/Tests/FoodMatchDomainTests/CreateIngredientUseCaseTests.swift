import Foundation
import Testing
@testable import FoodMatchDomain
import FoodMatchTestSupport

@Suite("CreateIngredientUseCase")
struct CreateIngredientUseCaseTests {
    @Test("Creates a trimmed ingredient with its typical shelf life")
    func createsIngredient() async throws {
        let repository = InMemoryIngredientRepository(ingredients: [])
        let sut = CreateIngredientUseCase(ingredientRepository: repository, makeId: { "new" })

        let ingredient = try await sut.execute(name: "  Nata  ", category: "Lácteos", expirationType: .high,
                                               isFreezerFriendly: false, defaultShelfLifeDays: 5)

        #expect(ingredient == Ingredient(id: "new", name: "Nata", category: "Lácteos", expirationType: .high,
                                         isFreezerFriendly: false, defaultShelfLifeDays: 5))
        #expect(try await repository.fetchAll() == [ingredient])
    }

    @Test("Durable ingredients keep no shelf life")
    func durableHasNoShelfLife() async throws {
        let sut = CreateIngredientUseCase(ingredientRepository: InMemoryIngredientRepository(ingredients: []), makeId: { "new" })
        let ingredient = try await sut.execute(name: "Lentejas", category: "Despensa", expirationType: .durable,
                                               isFreezerFriendly: false, defaultShelfLifeDays: 5)
        #expect(ingredient.defaultShelfLifeDays == nil)
    }

    @Test("An existing name (ignoring case and accents) returns that ingredient instead of a duplicate")
    func reusesExistingName() async throws {
        let existing = Ingredient(id: "lim", name: "Limón", category: "Frutas y verduras", expirationType: .high, isFreezerFriendly: false)
        let repository = InMemoryIngredientRepository(ingredients: [existing])
        let sut = CreateIngredientUseCase(ingredientRepository: repository, makeId: { "new" })

        let result = try await sut.execute(name: "limon", category: "Otros", expirationType: .durable,
                                           isFreezerFriendly: true, defaultShelfLifeDays: nil)

        #expect(result == existing)
        #expect(try await repository.fetchAll().count == 1)
    }

    @Test("An empty name throws")
    func emptyName() async {
        let sut = CreateIngredientUseCase(ingredientRepository: InMemoryIngredientRepository(ingredients: []))
        await #expect(throws: IngredientError.emptyName) {
            try await sut.execute(name: "   ", category: "Otros", expirationType: .high, isFreezerFriendly: false, defaultShelfLifeDays: nil)
        }
    }
}

@Suite("CreateIngredientUseCase with archived ingredients")
struct CreateArchivedIngredientTests {
    @Test("Creating an archived ingredient's name restores it instead of duplicating it")
    func restoresArchived() async throws {
        let archived = Ingredient(id: "cream", name: "Nata", category: "Lácteos", expirationType: .high,
                                  isFreezerFriendly: false, defaultShelfLifeDays: 5, isArchived: true)
        let repository = InMemoryIngredientRepository(ingredients: [archived])
        let sut = CreateIngredientUseCase(ingredientRepository: repository, makeId: { "new" })

        let ingredient = try await sut.execute(name: "nata", category: "Lácteos", expirationType: .high,
                                               isFreezerFriendly: false, defaultShelfLifeDays: 5)

        #expect(ingredient.id == "cream")
        #expect(!ingredient.isArchived)
        #expect(try await repository.fetchAll() == [archived.withArchived(false)])
    }
}
