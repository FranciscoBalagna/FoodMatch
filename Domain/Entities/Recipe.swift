import Foundation

struct Recipe: Identifiable, Codable, Equatable, Sendable {
    let id: String
    let name: String
    let photoUri: String?
    let url: String?               // Instagram Reel, TikTok o Web
    let ingredientIds: [String]
    let category: String
    let lazinessLevel: Int         // 1 = ensamblar en 5 min ... 5 = elaborado, ensucia ollas
    /// Si el PLATO YA COCINADO admite congelarse (para meal-prep / lotes).
    let isFreezerFriendly: Bool

    init(id: String, name: String, photoUri: String? = nil, url: String? = nil,
         ingredientIds: [String], category: String, lazinessLevel: Int, isFreezerFriendly: Bool) {
        self.id = id
        self.name = name
        self.photoUri = photoUri
        self.url = url
        self.ingredientIds = ingredientIds
        self.category = category
        self.lazinessLevel = min(max(lazinessLevel, 1), 5) // clamp defensivo: el rango de negocio es 1...5
        self.isFreezerFriendly = isFreezerFriendly
    }
}
