import Foundation
import FoodMatchDomain

/// What a recipe card shows in the Today deck and in the recipe screen (ADR 0012).
/// Built from a ranking result; views only lay it out.
public struct RecipeCard: Identifiable, Equatable, Sendable {
    public enum IngredientStatus: Equatable, Sendable {
        case atHome
        /// Only in the freezer while planning to eat now.
        case toThaw
        case missing
    }

    public struct IngredientLine: Identifiable, Equatable, Sendable {
        public let id: String
        public let name: String
        public let status: IngredientStatus
    }

    public let id: String
    public let name: String
    public let section: TodaySection
    /// The reason read right after the name (what it rescues or what is missing).
    public let mainBadge: ReasonBadge?
    /// The rest, read after: one quiet line.
    public let otherBadges: [ReasonBadge]
    /// For the deck card, which already lists what you have, what to thaw and what is missing:
    /// the first reason that is not about that (expiry, last time cooked), if any.
    public let cardMainBadge: ReasonBadge?
    /// The rest of those reasons for the card, one quiet line.
    public let cardOtherBadges: [ReasonBadge]
    public let ingredients: [IngredientLine]
    /// «Tienes 3 de 4 ingredientes».
    public let pantrySummary: String
    /// «Esfuerzo 2 de 5 · Se puede congelar».
    public let detailsLine: String
    /// Short groups for the card: what is at home (up to five names, then «y n más»), what to thaw, what is missing.
    public let atHomeSummary: String?
    public let toThawSummary: String?
    public let missingSummary: String?
    /// Everything a screen reader says for the card, in reading order.
    public let accessibilityLabel: String

    public init(result: RecipeRankingResult) {
        id = result.id
        name = result.recipe.name
        section = TodaySection(tier: result.availabilityTier)

        let badges = ReasonBadge.badges(for: result)
        mainBadge = badges.first
        // «Se puede congelar» already goes in the details line.
        let freezable = ReasonBadge(.freezerFriendlyDish)
        otherBadges = badges.dropFirst().filter { $0 != freezable }

        // The card's ingredient groups already say what is missing, what to thaw and that you have it all.
        let availability = Set(result.reasons.filter(\.isAboutAvailability).map(ReasonBadge.init))
        let cardBadges = ReasonBadge.badges(for: result, limit: .max)
            .filter { !availability.contains($0) && $0 != freezable }
            .prefix(3)
        cardMainBadge = cardBadges.first
        cardOtherBadges = Array(cardBadges.dropFirst())

        let missing = Set(result.missingIngredientIds)
        let toThaw = Set(result.ingredientIdsToThaw)
        let lines = result.ingredients.map { ingredient in
            let status: IngredientStatus = missing.contains(ingredient.id) ? .missing
                : toThaw.contains(ingredient.id) ? .toThaw
                : .atHome
            return IngredientLine(id: ingredient.id, name: ingredient.name, status: status)
        }
        ingredients = lines

        let total = result.recipe.ingredientIds.count
        let atHome = total - result.missingIngredientIds.count
        pantrySummary = atHome == total
            ? "Tienes los \(total) ingredientes"
            : "Tienes \(atHome) de \(total) ingredientes"
        detailsLine = (["Esfuerzo \(result.recipe.lazinessLevel) de 5"]
            + (result.recipe.isFreezerFriendly ? ["Se puede congelar"] : [])).joined(separator: " · ")

        func names(_ status: IngredientStatus) -> [String] { lines.filter { $0.status == status }.map(\.name) }
        atHomeSummary = Self.summary(names(.atHome), limit: 5)
        toThawSummary = Self.summary(names(.toThaw), limit: 5)
        let unnamedMissing = result.missingIngredientIds.count - names(.missing).count
        missingSummary = Self.summary(names(.missing) + (unnamedMissing > 0 ? ["\(unnamedMissing) sin ficha"] : []), limit: 5)

        accessibilityLabel = ([name] + badges.map(\.text) + [detailsLine, pantrySummary]).joined(separator: ", ")
    }

    /// «Pan, huevos y aguacate»; past `limit`, «Pan, huevos, … y 2 más». `nil` if empty.
    static func summary(_ names: [String], limit: Int) -> String? {
        guard !names.isEmpty else { return nil }
        let shown = names.count > limit ? Array(names.prefix(limit)) : names
        let rest = names.count - shown.count
        if rest > 0 { return shown.joined(separator: ", ") + " y \(rest) más" }
        if shown.count == 1 { return shown[0] }
        return shown.dropLast().joined(separator: ", ") + " y " + shown.last!
    }
}

private extension RankingReason {
    /// Reasons that only repeat what the ingredient groups show.
    var isAboutAvailability: Bool {
        switch self {
        case .missingIngredients, .needsThawing, .allIngredientsAvailable: true
        default: false
        }
    }
}
