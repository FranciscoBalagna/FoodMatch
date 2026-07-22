import Foundation

struct Ingredient: Identifiable, Codable, Equatable, Sendable {
    let id: String
    let name: String
    let category: String
    let expirationType: ExpirationType
    /// Si ESTE ingrediente admite congelación individual (p. ej. pan, carne cruda, caldo).
    let isFreezerFriendly: Bool
}
