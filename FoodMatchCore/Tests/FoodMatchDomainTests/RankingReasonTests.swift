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

    @Test("Availability: everything at home, missing count and what to thaw")
    func availabilityReasons() {
        let recipe = Fixtures.recipe("r", ["spinach", "chicken", "pasta"])
        let scorer = AvailabilityScorer(weight: 1)

        #expect(scorer.reasons(for: context(recipe: recipe, activeIds: ["spinach", "chicken", "pasta"]))
            == [.allIngredientsAvailable])
        #expect(scorer.reasons(for: context(recipe: recipe, activeIds: ["spinach"]))
            == [.missingIngredients(named: [ref(Fixtures.chicken), ref(Fixtures.pasta)], count: 2)])
        #expect(scorer.reasons(for: context(recipe: recipe, activeIds: ["spinach"], availableIds: ["spinach", "chicken"]))
            == [.needsThawing([ref(Fixtures.chicken)]), .missingIngredients(named: [ref(Fixtures.pasta)], count: 1)])
        // An id with no catalogue entry is counted but cannot be named.
        let orphan = Fixtures.recipe("o", ["spinach", "truffle"])
        #expect(scorer.reasons(for: context(recipe: orphan, activeIds: ["spinach"]))
            == [.missingIngredients(named: [], count: 1)])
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
        #expect(result.reasons == [
            .allIngredientsAvailable,
            .expiresSoon(ref(Fixtures.spinach), daysLeft: 1),
            .notCookedRecently(daysAgo: nil),
            .freezerFriendlyDish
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

    @Test("Craving mode explains only variety and freezing, never the pantry")
    func cravingReasons() async throws {
        let useCase = Fixtures.useCase(recipes: [Fixtures.recipe("salad", ["spinach"])], pantry: .empty)
        let result = try #require(try await useCase.execute(filters: Fixtures.filters(craving: true)).first)
        #expect(result.reasons == [.notCookedRecently(daysAgo: nil)])
    }
}
