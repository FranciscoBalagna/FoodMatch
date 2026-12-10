import Foundation

public struct Ingredient: Identifiable, Codable, Hashable, Sendable {
    public let id: String
    public let name: String
    public let category: String
    public let expirationType: ExpirationType
    /// Si ESTE ingrediente admite congelación individual (p. ej. pan, carne cruda, caldo).
    public let isFreezerFriendly: Bool
    /// Vida típica en nevera, en días. Sirve para estimar la caducidad cuando el usuario no la introduce.
    public let defaultShelfLifeDays: Int?
    /// Archivado: se borró mientras alguna receta lo usaba. Desaparece del catálogo y de los buscadores,
    /// pero las recetas lo siguen nombrando (ADR 0010).
    public let isArchived: Bool

    public init(id: String, name: String, category: String, expirationType: ExpirationType,
                isFreezerFriendly: Bool, defaultShelfLifeDays: Int? = nil, isArchived: Bool = false) {
        self.id = id
        self.name = name
        self.category = category
        self.expirationType = expirationType
        self.isFreezerFriendly = isFreezerFriendly
        self.defaultShelfLifeDays = defaultShelfLifeDays.map { max($0, 0) }
        self.isArchived = isArchived
    }

    /// The same ingredient, archived or restored.
    public func withArchived(_ archived: Bool) -> Ingredient {
        Ingredient(id: id, name: name, category: category, expirationType: expirationType,
                   isFreezerFriendly: isFreezerFriendly, defaultShelfLifeDays: defaultShelfLifeDays, isArchived: archived)
    }
}
