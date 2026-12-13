import Foundation
import Testing
@testable import FoodMatchDomain
import FoodMatchTestSupport

@Suite("RankRecipesUseCase")
struct RankRecipesUseCaseTests {
    // MARK: - Hard filters

    @Test("Recipes above today's effort ceiling are never shown")
    func effortCeilingIsAHardFilter() async throws {
        let sut = Fixtures.useCase(
            recipes: [Fixtures.recipe("easy", ["pasta"], laziness: 2), Fixtures.recipe("hard", ["pasta"], laziness: 4)],
            pantry: Fixtures.pantry(active: ["pasta"])
        )

        let results = try await sut.execute(filters: Fixtures.filters(laziness: 3))

        #expect(results.map(\.recipe.id) == ["easy"])
    }

    @Test("The effort ceiling still applies in craving mode")
    func effortCeilingAppliesInCravingMode() async throws {
        let sut = Fixtures.useCase(
            recipes: [Fixtures.recipe("easy", ["rice"], laziness: 1), Fixtures.recipe("hard", ["rice"], laziness: 5)],
            pantry: Fixtures.pantry()
        )

        let results = try await sut.execute(filters: Fixtures.filters(laziness: 2, craving: true))

        #expect(results.map(\.recipe.id) == ["easy"])
    }

    @Test("Recipes with no ingredients are discarded as corrupt data")
    func recipesWithoutIngredientsAreDiscarded() async throws {
        let sut = Fixtures.useCase(recipes: [Fixtures.recipe("empty", [])], pantry: Fixtures.pantry())

        let results = try await sut.execute(filters: Fixtures.filters(craving: true))

        #expect(results.isEmpty)
    }

    @Test("Every recipe is ranked, however much is missing; the fuller ones go first (ADR 0011)")
    func everyRecipeIsShown() async throws {
        let sut = Fixtures.useCase(
            recipes: [
                Fixtures.recipe("three-of-four", ["pasta", "tomato-sauce", "eggs", "spinach"]),
                Fixtures.recipe("two-of-four", ["pasta", "tomato-sauce", "rice", "chicken"])
            ],
            pantry: Fixtures.pantry(active: ["pasta", "tomato-sauce", "eggs"])
        )

        let results = try await sut.execute(filters: Fixtures.filters())

        #expect(results.map(\.recipe.id) == ["three-of-four", "two-of-four"])
        #expect(results.first?.matchPercentage == 0.75)
        #expect(results.last?.matchPercentage == 0.5)
        #expect(results.last?.missingIngredientIds == ["rice", "chicken"])
        #expect(results.first?.missingIngredientIds == ["spinach"])
        #expect(results.first?.isFullyAvailable == false)
    }

    @Test("Craving mode shows recipes even with an empty pantry")
    func cravingModeIgnoresPantry() async throws {
        let sut = Fixtures.useCase(recipes: [Fixtures.recipe("anything", ["chicken", "rice"])], pantry: Fixtures.pantry())

        let results = try await sut.execute(filters: Fixtures.filters(craving: true))

        #expect(results.map(\.recipe.id) == ["anything"])
        #expect(results.first?.matchPercentage == 0)
    }

    // MARK: - Timing preference

    @Test("NOW only counts fridge ingredients; frozen ones lower the match and must be thawed")
    func nowIgnoresFrozenIngredients() async throws {
        let sut = Fixtures.useCase(
            recipes: [Fixtures.recipe("chicken-rice", ["chicken", "rice"])],
            pantry: Fixtures.pantry(active: ["rice"], frozen: ["chicken"])
        )

        let results = try await sut.execute(filters: Fixtures.filters(timing: .now))

        #expect(results.first?.matchPercentage == 0.5)
        #expect(results.first?.missingIngredientIds == [])
        #expect(results.first?.ingredientIdsToThaw == ["chicken"])
        #expect(results.first?.isFullyAvailable == false)
    }

    @Test("TOMORROW also counts frozen ingredients (there is time to thaw)")
    func tomorrowIncludesFrozenIngredients() async throws {
        let sut = Fixtures.useCase(
            recipes: [Fixtures.recipe("chicken-rice", ["chicken", "rice"])],
            pantry: Fixtures.pantry(active: ["rice"], frozen: ["chicken"])
        )

        let results = try await sut.execute(filters: Fixtures.filters(timing: .tomorrow))

        #expect(results.first?.isFullyAvailable == true)
        #expect(results.first?.matchPercentage == 1)
    }

    // MARK: - Ranking

    @Test("A recipe that rescues perishable fridge ingredients ranks above one that only uses durables")
    func urgencyBoostsPerishables() async throws {
        let sut = Fixtures.useCase(
            recipes: [Fixtures.recipe("pasta-sauce", ["pasta", "tomato-sauce"]), Fixtures.recipe("spinach-eggs", ["spinach", "eggs"])],
            pantry: Fixtures.pantry(active: ["pasta", "tomato-sauce", "spinach", "eggs"])
        )

        let results = try await sut.execute(filters: Fixtures.filters())

        #expect(results.map(\.recipe.id) == ["spinach-eggs", "pasta-sauce"])
    }

    @Test("A recipe cooked yesterday ranks below an equivalent one never cooked")
    func varietyPenalizesRecentRecipes() async throws {
        let sut = Fixtures.useCase(
            recipes: [Fixtures.recipe("yesterday", ["pasta"]), Fixtures.recipe("never", ["rice"])],
            pantry: Fixtures.pantry(active: ["pasta", "rice"]),
            history: [MealHistoryEntry(id: "h1", recipeId: "yesterday", selectedAt: daysAgo(1))]
        )

        let results = try await sut.execute(filters: Fixtures.filters())

        #expect(results.map(\.recipe.id) == ["never", "yesterday"])
    }

    @Test("History older than the lookback window is ignored")
    func oldHistoryIsIgnored() async throws {
        let sut = Fixtures.useCase(
            recipes: [Fixtures.recipe("long-ago", ["pasta"])],
            pantry: Fixtures.pantry(active: ["pasta"]),
            history: [MealHistoryEntry(id: "h1", recipeId: "long-ago", selectedAt: daysAgo(60))]
        )

        let results = try await sut.execute(filters: Fixtures.filters())

        // Disponibilidad 1 · urgencia 0 · variedad 1 · congelación 0.4 → (0.4 + 0 + 0.2 + 0.04) / 1.0
        let score = try #require(results.first?.score)
        #expect(abs(score - 0.64) < 1e-9)
    }

    @Test("Scores are normalized to 0...1")
    func scoresAreNormalized() async throws {
        let sut = Fixtures.useCase(
            recipes: [Fixtures.recipe("perfect", ["spinach"], freezer: true), Fixtures.recipe("craving", ["chicken"])],
            pantry: Fixtures.pantry(active: ["spinach"])
        )

        for craving in [false, true] {
            let results = try await sut.execute(filters: Fixtures.filters(craving: craving))
            #expect(results.allSatisfy { (0...1).contains($0.score) })
        }
    }
}

// MARK: - Expiration dates

extension RankRecipesUseCaseTests {
    @Test("An ingredient expiring tomorrow ranks its recipe above one expiring in six days")
    func closerExpirationRanksHigher() async throws {
        let sut = Fixtures.useCase(
            recipes: [Fixtures.recipe("rice-dish", ["rice"]), Fixtures.recipe("pasta-dish", ["pasta"])],
            pantry: PantryState(items: [Fixtures.item("rice", expiresIn: 6), Fixtures.item("pasta", expiresIn: 1)])
        )

        let results = try await sut.execute(filters: Fixtures.filters())

        #expect(results.map(\.recipe.id) == ["pasta-dish", "rice-dish"])
    }

    @Test("Expired fridge units do not count as available")
    func expiredUnitsAreNotAvailable() async throws {
        let sut = Fixtures.useCase(
            recipes: [Fixtures.recipe("omelette", ["eggs"])],
            pantry: PantryState(items: [Fixtures.item("eggs", expiresIn: -1)])
        )

        let result = try #require(try await sut.execute(filters: Fixtures.filters()).first)
        #expect(result.missingIngredientIds == ["eggs"])
    }

    @Test("A non-expired unit keeps the ingredient available even if another unit expired")
    func oneGoodUnitIsEnough() async throws {
        let sut = Fixtures.useCase(
            recipes: [Fixtures.recipe("omelette", ["eggs"])],
            pantry: PantryState(items: [Fixtures.item("eggs", expiresIn: -1), Fixtures.item("eggs", expiresIn: 4)])
        )

        let results = try await sut.execute(filters: Fixtures.filters())

        #expect(results.first?.isFullyAvailable == true)
    }
}
