import Foundation
import FoodMatchDomain

/// Everything a pantry row shows, already formatted.
public struct PantryRow: Identifiable, Equatable, Sendable {
    public let id: String
    public let ingredientId: String
    public let title: String
    public let subtitle: String
    public let expirationLabel: String
    /// Read by VoiceOver as a single element: "Nata, Lácteos, caduca en 2 días".
    public let accessibilityLabel: String
    public let location: StorageLocation
    public let section: PantrySection?
    /// "Congelar" is only offered for fridge items whose ingredient can be frozen.
    public let canFreeze: Bool

    public init(detail: PantryItemDetail, formatter: PantryFormatter) {
        id = detail.id
        ingredientId = detail.ingredient.id
        title = detail.ingredient.name
        subtitle = detail.ingredient.category
        expirationLabel = formatter.expirationLabel(for: detail)
        accessibilityLabel = "\(detail.ingredient.name), \(detail.ingredient.category), \(formatter.spokenExpiration(for: detail))"
        location = detail.item.location
        section = PantrySection(status: detail.status)
        canFreeze = detail.item.location == .fridge && detail.ingredient.isFreezerFriendly
    }
}

/// One visible section of the fridge list.
public struct PantrySectionRows: Identifiable, Equatable, Sendable {
    public var id: PantrySection { section }
    public let section: PantrySection
    public let rows: [PantryRow]
}

/// Sheets presented from the pantry tab. Only one at a time.
public enum PantrySheet: Identifiable, Hashable, Sendable {
    case add
    case detail(itemId: String)
    case thaw(itemId: String)

    public var id: String {
        switch self {
        case .add: "add"
        case let .detail(itemId): "detail-\(itemId)"
        case let .thaw(itemId): "thaw-\(itemId)"
        }
    }
}
