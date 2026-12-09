import Foundation

public struct Ingredient: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let category: String
    public let expirationType: ExpirationType
    /// Si ESTE ingrediente admite congelación individual (p. ej. pan, carne cruda, caldo).
    public let isFreezerFriendly: Bool

    public init(id: String, name: String, category: String, expirationType: ExpirationType, isFreezerFriendly: Bool) {
        self.id = id
        self.name = name
        self.category = category
        self.expirationType = expirationType
        self.isFreezerFriendly = isFreezerFriendly
    }
}
