import Foundation
import Testing
@testable import FoodMatchDomain
import FoodMatchTestSupport

@Suite("Ranking reasons")
struct RankingReasonTests {
    private let byId = Dictionary(uniqueKeysWithValues: Fixtures.allIngredients.map { ($0.id, $0) })

    private func context(
        recipe: Recipe,
        activeIds: Set<String> = [],
        availableIds: Set<String>? = nil,
        expirations: [String: Date] = [:],
        lastSelectedAt: Date? = nil
    ) -> RecipeScoringContext {
        RecipeScoringContext(
            recipe: recipe,
            ingredientsById: byId,
            activeIds: activeIds,
            availableIds: availableIds,
            fridgeExpirationByIngredientId: expirations,
            matchPercentage: 1,
            lastSelectedAt: lastSelectedAt,
            now: referenceDate,
            calendar: testCalendar
        )
    }

    private func ref(_ ingredient: Ingredient) -> ReasonIngredient {
        ReasonIngredient(id: ingredient.id, name: ingredient.name)
    }

    @Test("Urgency names dated ingredients inside the window, closest first, then undated perishables")
    func urgencyReasons() {
        let recipe = Fixtures.recipe("r", ["spinach", "chicken", "eggs", "pasta"])
        let reasons = UrgencyScorer(weight: 1).reasons(for: context(
            recipe: recipe,
            activeIds: ["spinach", "chicken", "eggs", "pasta"],
            expirations: ["spinach": inDays(4), "chicken": inDays(1), "eggs": inDays(7)]
        ))
        // eggs at 7 days adds no urgency; pasta is durable.
        #expect(reasons == [
            .expiresSoon(ref(Fixtures.chicken), daysLeft: 1),
            .expiresSoon(ref(Fixtures.spinach), daysLeft: 4)
        ])

        let undated = UrgencyScorer(weight: 1).reasons(for: context(recipe: recipe, activeIds: ["spinach", "pasta"]))
        #expect(undated == [.usesPerishable(ref(Fixtures.spinach))])
    }

    @Test("Urgency ignores ingredients that are not in the fridge")
    func urgencyOnlyFridge() {
        let recipe = Fixtures.recipe("r", ["spinach"])
        let reasons = UrgencyScorer(weight: 1).reasons(for: context(recipe: recipe, activeIds: [], availableIds: ["spinach"]))
        #expect(reasons.isEmpty)
    }

    @Test("Availability: missing and thaw go first, everything at home goes last")
    func availabilityReasons() {
        let byId = self.byId
        #expect(RankRecipesUseCase.availabilityReasons(missingIds: [], toThawIds: [], ingredientsById: byId)
            == ([], [.allIngredientsAvailable]))
        let missing = RankRecipesUseCase.availabilityReasons(missingIds: ["chicken", "pasta"], toThawIds: [], ingredientsById: byId)
        #expect(missing.pinned == [.missingIngredients(named: [ref(Fixtures.chicken), ref(Fixtures.pasta)], count: 2)])
        #expect(missing.trailing.isEmpty)
        let both = RankRecipesUseCase.availabilityReasons(missingIds: ["pasta"], toThawIds: ["chicken"], ingredientsById: byId)
        #expect(both.pinned == [.missingIngredients(named: [ref(Fixtures.pasta)], count: 1), .needsThawing([ref(Fixtures.chicken)])])
        // An id with no catalogue entry is counted but cannot be named.
        let orphan = RankRecipesUseCase.availabilityReasons(missingIds: ["truffle"], toThawIds: [], ingredientsById: byId)
        #expect(orphan.pinned == [.missingIngredients(named: [], count: 1)])
    }

    @Test("Variety uses the cooldown window and counts calendar days", arguments: [
        (nil as Double?, RankingReason.notCookedRecently(daysAgo: nil)),
        (1.0, .cookedRecently(daysAgo: 1)),
        (3.0, .cookedRecently(daysAgo: 3)),
        (15.0, .notCookedRecently(daysAgo: 15))
    ])
    func varietyReasons(daysAgoValue: Double?, expected: RankingReason) {
        let reasons = VarietyScorer(weight: 1, cooldownDays: 10).reasons(for: context(
            recipe: Fixtures.recipe("r", ["pasta"]),
            lastSelectedAt: daysAgoValue.map(daysAgo)
        ))
        #expect(reasons == [expected])
    }

    @Test("Freezer-friendly dishes say so; the rest say nothing")
    func freezerReasons() {
        let scorer = FreezerFlexibilityScorer(weight: 1)
        #expect(scorer.reasons(for: context(recipe: Fixtures.recipe("r", ["pasta"], freezer: true))) == [.freezerFriendlyDish])
        #expect(scorer.reasons(for: context(recipe: Fixtures.recipe("r", ["pasta"]))).isEmpty)
    }

    @Test("The ranking orders reasons by how much each signal added to the score")
    func useCaseOrdersByContribution() async throws {
        let useCase = Fixtures.useCase(
            recipes: [Fixtures.recipe("salad", ["spinach"], freezer: true)],
            pantry: PantryState(items: [Fixtures.item("spinach", expiresIn: 1)])
        )
        let result = try #require(try await useCase.execute(filters: Fixtures.filters()).first)
        // availability 0.4 · urgency 0.3 · variety 0.2 · freezer 0.1
        // "Everything at home" goes last so it does not push out the more useful reasons (ADR 0011).
        #expect(result.reasons == [
            .expiresSoon(ref(Fixtures.spinach), daysLeft: 1),
            .notCookedRecently(daysAgo: nil),
            .freezerFriendlyDish,
            .allIngredientsAvailable
        ])
    }

    @Test("What is missing goes first, even when other signals added more to the score (ADR 0011)")
    func missingGoesFirst() async throws {
        let useCase = Fixtures.useCase(
            recipes: [Fixtures.recipe("salad", ["spinach", "chicken"], freezer: true)],
            pantry: PantryState(items: [Fixtures.item("spinach", expiresIn: 1)])
        )
        let result = try #require(try await useCase.execute(filters: Fixtures.filters()).first)
        // By contribution, urgency (0.3) and variety (0.2) outweigh availability (0.4 × 0.5): missing still leads.
        #expect(result.reasons.first == .missingIngredients(named: [ref(Fixtures.chicken)], count: 1))
        #expect(result.reasons.contains(.expiresSoon(ref(Fixtures.spinach), daysLeft: 1)))
    }

    @Test("Planning for tomorrow tells what to thaw")
    func useCaseThawing() async throws {
        let useCase = Fixtures.useCase(
            recipes: [Fixtures.recipe("stew", ["chicken", "rice"])],
            pantry: Fixtures.pantry(active: ["rice"], frozen: ["chicken"])
        )
        let result = try #require(try await useCase.execute(filters: Fixtures.filters(timing: .tomorrow)).first)
        #expect(result.reasons.contains(.needsThawing([ref(Fixtures.chicken)])))
        #expect(result.reasons.contains(.allIngredientsAvailable))
    }

    @Test("Craving mode still says what is missing, even though the pantry does not score")
    func cravingReasons() async throws {
        let useCase = Fixtures.useCase(recipes: [Fixtures.recipe("salad", ["spinach"])], pantry: .empty)
        let result = try #require(try await useCase.execute(filters: Fixtures.filters(craving: true)).first)
        #expect(result.reasons == [
            .missingIngredients(named: [ref(Fixtures.spinach)], count: 1),
            .notCookedRecently(daysAgo: nil)
        ])
    }

    @Test("Eating now, a frozen ingredient is something to thaw, not something missing")
    func frozenNowIsThawNotMissing() async throws {
        let useCase = Fixtures.useCase(
            recipes: [Fixtures.recipe("stew", ["chicken", "rice"])],
            pantry: Fixtures.pantry(active: ["rice"], frozen: ["chicken"])
        )
        let result = try #require(try await useCase.execute(filters: Fixtures.filters()).first)
        #expect(result.reasons.first == .needsThawing([ref(Fixtures.chicken)]))
        #expect(!result.reasons.contains { if case .missingIngredients = $0 { true } else { false } })
        #expect(result.missingIngredientIds.isEmpty)
        #expect(result.ingredientIdsToThaw == ["chicken"])
        #expect(!result.isFullyAvailable)
        #expect(result.availabilityTier == 1)
        // It still counts as not available for the score.
        #expect(result.matchPercentage == 0.5)
    }
}

@Suite("Availability tiers (ADR 0011)")
struct AvailabilityTierTests {
    @Test("Tier by what is missing and what must be thawed first", arguments: [
        (0, false, 0), (0, true, 1), (1, false, 2), (1, true, 2), (2, false, 3), (3, false, 4), (4, false, 5), (7, false, 5)
    ])
    func tiers(missing: Int, mustThaw: Bool, expected: Int) {
        #expect(RankRecipesUseCase.availabilityTier(missingCount: missing, mustThaw: mustThaw) == expected)
    }

    @Test("A recipe you can cook now comes before a higher-scoring one that misses something")
    func cookableFirst() async throws {
        // "rescue" scores higher (spinach expires today, never cooked, freezer-friendly) but misses chicken.
        // "plain" uses only durables, so it scores lower, but everything is at home.
        let useCase = Fixtures.useCase(
            recipes: [
                Fixtures.recipe("rescue", ["spinach", "chicken", "eggs", "rice"], freezer: true),
                Fixtures.recipe("plain", ["pasta", "tomato-sauce"])
            ],
            pantry: PantryState(items: [
                Fixtures.item("spinach", expiresIn: 0), Fixtures.item("eggs", expiresIn: 0), Fixtures.item("rice"),
                Fixtures.item("pasta"), Fixtures.item("tomato-sauce")
            ]),
            history: [MealHistoryEntry(id: "h", recipeId: "plain", selectedAt: daysAgo(2))]
        )
        let results = try await useCase.execute(filters: Fixtures.filters())
        let rescue = try #require(results.first { $0.id == "rescue" })
        let plain = try #require(results.first { $0.id == "plain" })
        #expect(rescue.score > plain.score)
        #expect(results.map(\.id) == ["plain", "rescue"])
    }

    @Test("Inside a tier, the score still decides")
    func scoreInsideTier() async throws {
        let useCase = Fixtures.useCase(
            recipes: [Fixtures.recipe("durable", ["pasta", "chicken"]), Fixtures.recipe("urgent", ["spinach", "chicken"])],
            pantry: PantryState(items: [Fixtures.item("pasta"), Fixtures.item("spinach", expiresIn: 0)])
        )
        let results = try await useCase.execute(filters: Fixtures.filters())
        #expect(results.map(\.availabilityTier) == [2, 2])
        #expect(results.map(\.id) == ["urgent", "durable"])
    }

    @Test("Craving mode ignores the tiers and orders by score only")
    func cravingIgnoresTiers() async throws {
        let useCase = Fixtures.useCase(
            recipes: [Fixtures.recipe("missing", ["chicken"], freezer: true), Fixtures.recipe("complete", ["pasta"])],
            pantry: Fixtures.pantry(active: ["pasta"])
        )
        let results = try await useCase.execute(filters: Fixtures.filters(craving: true))
        #expect(results.map(\.id) == ["missing", "complete"])
    }
}
