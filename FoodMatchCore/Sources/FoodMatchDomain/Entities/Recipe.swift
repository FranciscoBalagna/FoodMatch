import Foundation

public struct Recipe: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let photoUri: String?
    public let url: String?               // Instagram Reel, TikTok o Web
    public let ingredientIds: [String]
    public let category: String
    public let lazinessLevel: Int         // 1 = ensamblar en 5 min ... 5 = elaborado, ensucia ollas
    /// Si el PLATO YA COCINADO admite congelarse (para meal-prep / lotes).
    public let isFreezerFriendly: Bool

    public init(id: String, name: String, photoUri: String? = nil, url: String? = nil,
         ingredientIds: [String], category: String, lazinessLevel: Int, isFreezerFriendly: Bool) {
        self.id = id
        self.name = name
        self.photoUri = photoUri
        self.url = url
        // Dedup defensivo (conserva el orden): un ingrediente repetido no debe contar dos veces en la coincidencia.
        var seen = Set<String>()
        self.ingredientIds = ingredientIds.filter { seen.insert($0).inserted }
        self.category = category
        self.lazinessLevel = min(max(lazinessLevel, 1), 5) // clamp defensivo: el rango de negocio es 1...5
        self.isFreezerFriendly = isFreezerFriendly
    }
}
