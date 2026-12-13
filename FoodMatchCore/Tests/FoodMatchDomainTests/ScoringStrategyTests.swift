import Foundation
import Testing
@testable import FoodMatchDomain
import FoodMatchTestSupport

@Suite("Scoring strategies")
struct ScoringStrategyTests {
    private func context(
        recipe: Recipe = Fixtures.recipe("r", ["spinach", "chicken", "pasta"]),
        activeIds: Set<String> = [],
        expirations: [String: Date] = [:],
        matchPercentage: Double = 0,
        lastSelectedAt: Date? = nil
    ) -> RecipeScoringContext {
        RecipeScoringContext(
            recipe: recipe,
            ingredientsById: Dictionary(uniqueKeysWithValues: Fixtures.allIngredients.map { ($0.id, $0) }),
            activeIds: activeIds,
            fridgeExpirationByIngredientId: expirations,
            matchPercentage: matchPercentage,
            lastSelectedAt: lastSelectedAt,
            now: referenceDate,
            calendar: testCalendar
        )
    }

    @Test("Availability is the match percentage")
    func availability() {
        #expect(AvailabilityScorer(weight: 1).score(for: context(matchPercentage: 0.8)) == 0.8)
    }

    @Test("Urgency weighs perishable fridge ingredients over the whole recipe")
    func urgency() {
        // spinach (HIGH, no congelable) = 1.0 · chicken (HIGH, congelable) = 0.6 · pasta (DURABLE) = 0 → 1.6 / 3
        let score = UrgencyScorer(weight: 1).score(for: context(activeIds: ["spinach", "chicken", "pasta"]))
        #expect(abs(score - 1.6 / 3) < 1e-9)
    }

    @Test("Urgency by days left is linear between 1 day (max) and 7 days (none)", arguments: [
        (-1, 1.0), (0, 1.0), (1, 1.0), (4, 0.5), (6, 1.0 / 6), (7, 0.0), (30, 0.0)
    ])
    func urgencyByDaysLeft(daysLeft: Int, expected: Double) {
        #expect(abs(UrgencyScorer(weight: 1).urgency(daysLeft: daysLeft) - expected) < 1e-9)
    }

    @Test("A known expiration date overrides the perishable/durable estimate")
    func urgencyUsesExpirationDate() {
        let recipe = Fixtures.recipe("r", ["spinach", "pasta"])
        // spinach (HIGH) caduca en 10 días → 0 · pasta (DURABLE) caduca mañana → 1 → 1 / 2
        let score = UrgencyScorer(weight: 1).score(for: context(
            recipe: recipe,
            activeIds: ["spinach", "pasta"],
            expirations: ["spinach": inDays(10), "pasta": inDays(1)]
        ))
        #expect(abs(score - 0.5) < 1e-9)
    }

    @Test("Frozen ingredients generate no urgency")
    func urgencyIgnoresNonActive() {
        #expect(UrgencyScorer(weight: 1).score(for: context(activeIds: [])) == 0)
    }

    @Test("Variety", arguments: [
        (nil as Double?, 1.0),
        (0, 0.0),
        (5, 0.5),
        (10, 1.0),
        (30, 1.0)
    ])
    func variety(daysSinceLastCooked: Double?, expected: Double) {
        let lastSelectedAt = daysSinceLastCooked.map(daysAgo)
        let score = VarietyScorer(weight: 1, cooldownDays: 10).score(for: context(lastSelectedAt: lastSelectedAt))
        #expect(abs(score - expected) < 1e-9)
    }

    @Test("Freezer flexibility favours freezable dishes")
    func freezerFlexibility() {
        let scorer = FreezerFlexibilityScorer(weight: 1)
        #expect(scorer.score(for: context(recipe: Fixtures.recipe("f", ["rice"], freezer: true))) == 1.0)
        #expect(scorer.score(for: context(recipe: Fixtures.recipe("n", ["rice"], freezer: false))) == 0.4)
    }

    @Test("Default weights add up to 1 in both modes", arguments: [false, true])
    func defaultWeightsSumToOne(cravingMode: Bool) {
        let total = DefaultRecipeScoringStrategyProvider().strategies(cravingMode: cravingMode).reduce(0) { $0 + $1.weight }
        #expect(abs(total - 1) < 1e-9)
    }

    @Test("Craving mode turns off pantry signals")
    func cravingModeDropsPantrySignals() {
        let strategies = DefaultRecipeScoringStrategyProvider().strategies(cravingMode: true)
        #expect(!strategies.contains { $0 is AvailabilityScorer || $0 is UrgencyScorer })
    }
}
