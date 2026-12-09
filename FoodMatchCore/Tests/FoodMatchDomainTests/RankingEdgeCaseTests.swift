import Foundation
import Testing
@testable import FoodMatchDomain

@Suite("RankRecipesUseCase edge cases")
struct RankingEdgeCaseTests {
    @Test("Duplicate ingredient ids in the catalog do not crash the ranking")
    func duplicateCatalogIdsDoNotCrash() async throws {
        let duplicate = Ingredient(id: "spinach", name: "Spinach (dup)", category: "vegetables", expirationType: .durable, isFreezerFriendly: true)
        let sut = Fixtures.useCase(
            recipes: [Fixtures.recipe("spinach-salad", ["spinach"])],
            pantry: Fixtures.pantry(active: ["spinach"]),
            ingredients: Fixtures.allIngredients + [duplicate]
        )

        let results = try await sut.execute(filters: Fixtures.filters())

        #expect(results.map(\.recipe.id) == ["spinach-salad"])
    }

    @Test("When the catalog repeats an id, the first ingredient wins")
    func firstCatalogEntryWins() async throws {
        let durableCopy = Ingredient(id: "spinach", name: "Spinach (dup)", category: "vegetables", expirationType: .durable, isFreezerFriendly: false)
        let firstWins = Fixtures.useCase(
            recipes: [Fixtures.recipe("spinach-salad", ["spinach"])],
            pantry: Fixtures.pantry(active: ["spinach"]),
            ingredients: [Fixtures.spinach, durableCopy]
        )
        let durableOnly = Fixtures.useCase(
            recipes: [Fixtures.recipe("spinach-salad", ["spinach"])],
            pantry: Fixtures.pantry(active: ["spinach"]),
            ingredients: [durableCopy]
        )

        let perishableScore = try #require(try await firstWins.execute(filters: Fixtures.filters()).first?.score)
        let durableScore = try #require(try await durableOnly.execute(filters: Fixtures.filters()).first?.score)

        #expect(perishableScore > durableScore)
    }

    @Test("An ingredient id missing from the catalog counts as missing, not as a crash")
    func orphanIngredientIdIsMissing() async throws {
        let sut = Fixtures.useCase(
            recipes: [Fixtures.recipe("truffle-pasta", ["pasta", "tomato-sauce", "eggs", "truffle"])],
            pantry: Fixtures.pantry(active: ["pasta", "tomato-sauce", "eggs"])
        )

        let result = try #require(try await sut.execute(filters: Fixtures.filters()).first)

        #expect(result.matchPercentage == 0.75)
        #expect(result.missingIngredientIds == ["truffle"])
        #expect((0...1).contains(result.score))
    }

    @Test("An orphan id that is in the pantry counts as available but adds no urgency")
    func orphanIdInPantryAddsNoUrgency() async throws {
        let sut = Fixtures.useCase(
            recipes: [Fixtures.recipe("mystery", ["truffle"]), Fixtures.recipe("rice-bowl", ["rice"])],
            pantry: Fixtures.pantry(active: ["truffle", "rice"])
        )

        let results = try await sut.execute(filters: Fixtures.filters())

        #expect(results.count == 2)
        #expect(results.allSatisfy { $0.isFullyAvailable })
        // Sin datos del catálogo se comporta como un ingrediente duradero: mismo score que el arroz.
        #expect(abs(results[0].score - results[1].score) < 1e-9)
    }

    @Test("A repeated ingredient inside a recipe is counted once")
    func repeatedRecipeIngredientCountsOnce() async throws {
        let recipe = Fixtures.recipe("double-pasta", ["pasta", "pasta", "pasta", "spinach"])
        let sut = Fixtures.useCase(recipes: [recipe], pantry: Fixtures.pantry(active: ["pasta"]))

        let results = try await sut.execute(filters: Fixtures.filters())

        #expect(recipe.ingredientIds == ["pasta", "spinach"])
        #expect(results.isEmpty) // 1 de 2 = 50 %, no 75 %
    }

    @Test("An empty pantry without craving mode shows nothing")
    func emptyPantryWithoutCravingShowsNothing() async throws {
        let sut = Fixtures.useCase(
            recipes: [Fixtures.recipe("pasta-sauce", ["pasta", "tomato-sauce"]), Fixtures.recipe("rice", ["rice"])],
            pantry: Fixtures.pantry()
        )

        let results = try await sut.execute(filters: Fixtures.filters(timing: .tomorrow))

        #expect(results.isEmpty)
    }

    @Test("An empty catalog with an empty pantry returns no results in any mode", arguments: [false, true])
    func emptyEverything(craving: Bool) async throws {
        let sut = Fixtures.useCase(recipes: [], pantry: Fixtures.pantry(), ingredients: [])

        let results = try await sut.execute(filters: Fixtures.filters(craving: craving))

        #expect(results.isEmpty)
    }

    @Test("History dated in the future (device clock changed) keeps scores in 0...1")
    func futureHistoryIsClamped() async throws {
        let sut = Fixtures.useCase(
            recipes: [Fixtures.recipe("future", ["pasta"]), Fixtures.recipe("yesterday", ["rice"])],
            pantry: Fixtures.pantry(active: ["pasta", "rice"]),
            history: [
                MealHistoryEntry(id: "h1", recipeId: "future", selectedAt: daysAgo(-3)),
                MealHistoryEntry(id: "h2", recipeId: "yesterday", selectedAt: daysAgo(1))
            ]
        )

        let results = try await sut.execute(filters: Fixtures.filters())

        #expect(results.allSatisfy { (0...1).contains($0.score) })
        // Una fecha futura se trata como «cocinada ahora mismo»: no puede ganar a una de ayer.
        #expect(results.map(\.recipe.id) == ["yesterday", "future"])
    }

    @Test("The most recent history entry decides the variety penalty")
    func mostRecentEntryWins() async throws {
        let sut = Fixtures.useCase(
            recipes: [Fixtures.recipe("repeat", ["pasta"]), Fixtures.recipe("other", ["rice"])],
            pantry: Fixtures.pantry(active: ["pasta", "rice"]),
            history: [
                MealHistoryEntry(id: "h1", recipeId: "repeat", selectedAt: daysAgo(1)),
                MealHistoryEntry(id: "h2", recipeId: "repeat", selectedAt: daysAgo(20)),
                MealHistoryEntry(id: "h3", recipeId: "other", selectedAt: daysAgo(10))
            ]
        )

        let results = try await sut.execute(filters: Fixtures.filters())

        #expect(results.map(\.recipe.id) == ["other", "repeat"])
    }
}
