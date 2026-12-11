import Foundation

/// An ingredient named in a reason. Carries the name so the UI can phrase it without loading the catalogue.
public struct ReasonIngredient: Equatable, Hashable, Sendable {
    public let id: String
    public let name: String

    public init(id: String, name: String) {
        self.id = id
        self.name = name
    }

    init(_ ingredient: Ingredient) {
        self.init(id: ingredient.id, name: ingredient.name)
    }
}

/// Why a recipe got its position in the ranking (ADR 0009). Structured data, never UI text:
/// the presentation layer turns each reason into a label, an icon and a tone.
public enum RankingReason: Equatable, Sendable {
    /// A fridge ingredient expires within the urgency window. `daysLeft` is 0 for today.
    case expiresSoon(ReasonIngredient, daysLeft: Int)
    /// A perishable fridge ingredient with no known date: better used soon.
    case usesPerishable(ReasonIngredient)
    /// Planning for tomorrow: these ingredients are in the freezer and need thawing.
    case needsThawing([ReasonIngredient])
    case allIngredientsAvailable
    /// Not at home (or, planning for now, only in the freezer). `count` includes ingredients with no catalogue entry,
    /// which cannot be named; `named` lists the ones that can, in recipe order.
    case missingIngredients(named: [ReasonIngredient], count: Int)
    /// `daysAgo` is `nil` if the recipe has never been cooked.
    case notCookedRecently(daysAgo: Int?)
    case cookedRecently(daysAgo: Int)
    /// The cooked dish can be frozen (cook extra, freeze the rest).
    case freezerFriendlyDish
}
