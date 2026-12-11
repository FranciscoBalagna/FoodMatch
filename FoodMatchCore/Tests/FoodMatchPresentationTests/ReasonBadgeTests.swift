import Foundation
import Testing
import FoodMatchDomain
import FoodMatchPresentation

@Suite("ReasonBadge")
struct ReasonBadgeTests {
    private let cream = ReasonIngredient(id: "cream", name: "Nata")
    private let chicken = ReasonIngredient(id: "chicken", name: "Pollo")
    private let peas = ReasonIngredient(id: "peas", name: "Guisantes")

    @Test("Each reason has its text and tone", arguments: [
        (RankingReason.expiresSoon(ReasonIngredient(id: "cream", name: "Nata"), daysLeft: 0), "Nata caduca hoy", ReasonBadge.Tone.urgent),
        (.expiresSoon(ReasonIngredient(id: "cream", name: "Nata"), daysLeft: 1), "Nata caduca mañana", .urgent),
        (.expiresSoon(ReasonIngredient(id: "cream", name: "Nata"), daysLeft: 4), "Nata caduca en 4 días", .warning),
        (.usesPerishable(ReasonIngredient(id: "cream", name: "Nata")), "Gasta pronto: nata", .warning),
        (.allIngredientsAvailable, "Lo tienes todo", .positive),
        (.missingIngredients(named: [ReasonIngredient(id: "cream", name: "Nata")], count: 1), "Falta: nata", .warning),
        (.missingIngredients(named: [ReasonIngredient(id: "cream", name: "Nata"), ReasonIngredient(id: "chicken", name: "Pollo")], count: 2),
         "Faltan: nata y pollo", .warning),
        (.missingIngredients(named: [ReasonIngredient(id: "cream", name: "Nata")], count: 3), "Faltan 3 ingredientes", .warning),
        (.missingIngredients(named: [], count: 1), "Falta 1 ingrediente", .warning),
        (.notCookedRecently(daysAgo: nil), "Nunca la has hecho", .positive),
        (.notCookedRecently(daysAgo: 21), "Hace 21 días que no la haces", .positive),
        (.cookedRecently(daysAgo: 1), "La hiciste ayer", .neutral),
        (.cookedRecently(daysAgo: 4), "La hiciste hace 4 días", .neutral),
        (.freezerFriendlyDish, "Se puede congelar", .neutral)
    ])
    func textAndTone(reason: RankingReason, text: String, tone: ReasonBadge.Tone) {
        let badge = ReasonBadge(reason)
        #expect(badge.text == text)
        #expect(badge.tone == tone)
        #expect(!badge.systemImage.isEmpty)
    }

    @Test("Thawing lists one, two or more ingredients")
    func thawingList() {
        #expect(ReasonBadge(.needsThawing([chicken])).text == "Descongela pollo")
        #expect(ReasonBadge(.needsThawing([chicken, cream])).text == "Descongela pollo y nata")
        #expect(ReasonBadge(.needsThawing([chicken, cream, peas])).text == "Descongela pollo, nata y 1 más")
    }

    @Test("A recipe shows at most three badges, in the domain's order, without repeats")
    func limitAndOrder() {
        let result = RecipeRankingResult(
            recipe: Recipe(id: "r", name: "R", ingredientIds: ["cream"], category: "main", lazinessLevel: 1, isFreezerFriendly: true),
            score: 1, matchPercentage: 1, missingIngredientIds: [], isFullyAvailable: true,
            reasons: [.allIngredientsAvailable, .allIngredientsAvailable, .expiresSoon(cream, daysLeft: 1),
                      .notCookedRecently(daysAgo: nil), .freezerFriendlyDish]
        )
        #expect(ReasonBadge.badges(for: result).map(\.text) == ["Lo tienes todo", "Nata caduca mañana", "Nunca la has hecho"])
        #expect(ReasonBadge.badges(for: result, limit: 0).isEmpty)
    }
}
