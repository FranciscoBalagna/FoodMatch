import Foundation
import FoodMatchDomain

/// The three groups of the Today list, from the availability tier of each recipe (ADR 0011, FUNCIONALIDADES).
public enum TodaySection: Int, CaseIterable, Comparable, Hashable, Sendable {
    /// Everything is at home (thawing included): it can be cooked today.
    case ready
    /// Missing 1 to 3 ingredients.
    case missingSome
    /// Missing 4 or more.
    case incomplete

    public init(tier: Int) {
        switch tier {
        case ...1: self = .ready
        case 2...4: self = .missingSome
        default: self = .incomplete
        }
    }

    public var title: String {
        switch self {
        case .ready: "Listas para hacer"
        case .missingSome: "Faltan algunos ingredientes"
        case .incomplete: "Incompletas"
        }
    }

    public static func < (lhs: TodaySection, rhs: TodaySection) -> Bool { lhs.rawValue < rhs.rawValue }
}

/// One group of the Today list with its recipes, already in ranking order.
public struct TodaySectionRows: Identifiable, Sendable {
    public let section: TodaySection
    public let recipes: [RecipeRankingResult]
    public var id: TodaySection { section }
}
