import Foundation
import Testing
import FoodMatchDomain
@testable import FoodMatchPresentation
import FoodMatchTestSupport

@Suite("RecipeCard")
struct RecipeCardTests {
    private func rank(_ recipe: Recipe, pantry: PantryState, timing: TimingPreference = .now) async throws -> RecipeCard {
        let result = try #require(try await Fixtures.useCase(recipes: [recipe], pantry: pantry)
            .execute(filters: Fixtures.filters(timing: timing)).first)
        return RecipeCard(result: result)
    }

    @Test("Splits ingredients into at home, to thaw and missing, in recipe order")
    func ingredientGroups() async throws {
        let card = try await rank(
            Fixtures.recipe("bowl", ["rice", "chicken", "spinach", "eggs"], laziness: 2, freezer: true),
            pantry: Fixtures.pantry(active: ["rice", "eggs"], frozen: ["chicken"])
        )

        #expect(card.ingredients.map(\.status) == [.atHome, .toThaw, .missing, .atHome])
        #expect(card.atHomeSummary == "Rice y Eggs")
        #expect(card.toThawSummary == "Chicken")
        #expect(card.missingSummary == "Spinach")
        #expect(card.pantrySummary == "Tienes 3 de 4 ingredientes")
        #expect(card.detailsLine == "Esfuerzo 2 de 5 · Se puede congelar")
        #expect(card.section == .missingSome)
        // What is missing leads; "Se puede congelar" is not repeated among the other reasons.
        #expect(card.mainBadge?.text == "Falta: spinach")
        #expect(!card.otherBadges.map(\.text).contains("Se puede congelar"))
        // The deck card already lists them in groups, so it does not repeat «Falta» or «Descongela».
        let cardTexts = ([card.cardMainBadge].compactMap { $0 } + card.cardOtherBadges).map(\.text)
        #expect(!cardTexts.contains { $0.hasPrefix("Falta") || $0.hasPrefix("Descongela") || $0 == "Se puede congelar" })
        #expect(card.cardMainBadge?.text == "Nunca la has hecho")
    }

    @Test("A complete recipe says so and has nothing missing")
    func complete() async throws {
        let card = try await rank(Fixtures.recipe("salad", ["spinach", "eggs"]), pantry: Fixtures.pantry(active: ["spinach", "eggs"]))
        #expect(card.pantrySummary == "Tienes los 2 ingredientes")
        #expect(card.missingSummary == nil)
        #expect(card.toThawSummary == nil)
        #expect(card.detailsLine == "Esfuerzo 1 de 5")
        #expect(card.section == .ready)
        #expect(card.accessibilityLabel.hasPrefix("salad, "))
        #expect(card.cardMainBadge?.text == "Gasta pronto: spinach")
        #expect(!([card.cardMainBadge].compactMap { $0 } + card.cardOtherBadges).map(\.text).contains("Lo tienes todo"))
    }

    @Test("Long ingredient lists are cut after five names", arguments: [
        ([String](), nil as String?),
        (["Pan"], "Pan"),
        (["Pan", "Huevos", "Aguacate"], "Pan, Huevos y Aguacate"),
        (["A", "B", "C", "D", "E", "F", "G"], "A, B, C, D, E y 2 más")
    ])
    func summary(names: [String], expected: String?) {
        #expect(RecipeCard.summary(names, limit: 5) == expected)
    }
}
