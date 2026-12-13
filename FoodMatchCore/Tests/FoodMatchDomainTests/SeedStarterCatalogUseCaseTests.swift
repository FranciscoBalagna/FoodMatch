import Foundation
import Testing
@testable import FoodMatchDomain
import FoodMatchTestSupport

@Suite("Starter catalogue")
struct SeedStarterCatalogUseCaseTests {
    @Test("The starter catalogue has 50 ingredients with unique ids and coherent shelf lives")
    func catalogueIsCoherent() {
        let catalog = StarterCatalog.ingredients
        #expect(catalog.count == 50)
        #expect(Set(catalog.map(\.id)).count == 50)
        #expect(catalog.filter { $0.expirationType == .durable }.allSatisfy { $0.defaultShelfLifeDays == nil })
        #expect(catalog.filter { $0.expirationType == .high }.allSatisfy { ($0.defaultShelfLifeDays ?? 0) > 0 })
        #expect(catalog.filter { $0.category == StarterCatalog.frozenCategory }.allSatisfy { $0.isFreezerFriendly })
    }

    @Test("Seeds an empty catalogue once")
    func seedsOnce() async throws {
        let ingredients = InMemoryIngredientRepository(ingredients: [])
        let onboarding = InMemoryOnboardingStateRepository()
        let sut = SeedStarterCatalogUseCase(ingredientRepository: ingredients, onboardingState: onboarding)

        #expect(try await sut.execute())
        #expect(try await ingredients.fetchAll().count == 50)
        #expect(await onboarding.seeded)

        // The user deletes one: it does not come back.
        try await ingredients.remove(id: "tomato", archive: false)
        #expect(try await sut.execute() == false)
        #expect(try await ingredients.fetchAll().count == 49)
    }

    @Test("Deleting every ingredient does not bring the catalogue back")
    func noReseedAfterEmptying() async throws {
        let ingredients = InMemoryIngredientRepository(ingredients: [])
        let sut = SeedStarterCatalogUseCase(ingredientRepository: ingredients, onboardingState: InMemoryOnboardingStateRepository(seeded: true))
        #expect(try await sut.execute() == false)
        #expect(try await ingredients.fetchAll().isEmpty)
    }

    @Test("A catalogue that already has ingredients is left alone")
    func existingCatalogue() async throws {
        let ingredients = InMemoryIngredientRepository(ingredients: [Fixtures.eggs])
        let onboarding = InMemoryOnboardingStateRepository()
        let sut = SeedStarterCatalogUseCase(ingredientRepository: ingredients, onboardingState: onboarding)

        #expect(try await sut.execute() == false)
        #expect(try await ingredients.fetchAll() == [Fixtures.eggs])
        #expect(await onboarding.seeded)
    }
}
