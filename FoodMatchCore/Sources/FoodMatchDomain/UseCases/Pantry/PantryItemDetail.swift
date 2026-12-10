import Foundation

/// Una unidad de la despensa lista para mostrarse: con su ingrediente y su estado de caducidad ya resueltos.
public struct PantryItemDetail: Identifiable, Equatable, Sendable {
    public var id: String { item.id }
    public let item: PantryItem
    public let ingredient: Ingredient
    /// `nil` si no hay fecha o la unidad está congelada.
    public let daysUntilExpiration: Int?
    public let status: ExpirationStatus

    public init(item: PantryItem, ingredient: Ingredient, daysUntilExpiration: Int?, status: ExpirationStatus) {
        self.item = item
        self.ingredient = ingredient
        self.daysUntilExpiration = daysUntilExpiration
        self.status = status
    }
}
