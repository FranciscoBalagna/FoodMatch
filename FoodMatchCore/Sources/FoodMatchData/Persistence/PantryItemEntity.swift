import Foundation
import SwiftData
import FoodMatchDomain

extension FoodMatchSchemaV1 {
    /// Una fila por unidad de la despensa. Todas las propiedades son opcionales o tienen valor por defecto
    /// y no hay `.unique`, para que el modelo sea compatible con CloudKit (Fase 5). Ver ADR 0006.
    @Model
    final class PantryItemEntity {
        var id: String = ""
        var ingredientId: String = ""
        /// `StorageLocation.rawValue`: guardarlo como texto permite filtrar con `#Predicate`.
        var location: String = StorageLocation.fridge.rawValue
        var addedAt: Date = Date.distantPast
        var expiresAt: Date?

        init(id: String, ingredientId: String, location: StorageLocation, addedAt: Date, expiresAt: Date?) {
            self.id = id
            self.ingredientId = ingredientId
            self.location = location.rawValue
            self.addedAt = addedAt
            self.expiresAt = expiresAt
        }

        func update(from item: PantryItem) {
            ingredientId = item.ingredientId
            location = item.location.rawValue
            expiresAt = item.expiresAt
        }
    }
}

typealias PantryItemEntity = FoodMatchSchemaV1.PantryItemEntity

extension PantryItemEntity {
    func toDomain() -> PantryItem {
        PantryItem(id: id, ingredientId: ingredientId, location: StorageLocation(rawValue: location) ?? .fridge,
                   addedAt: addedAt, expiresAt: expiresAt)
    }

    static func fromDomain(_ item: PantryItem) -> PantryItemEntity {
        PantryItemEntity(id: item.id, ingredientId: item.ingredientId, location: item.location,
                         addedAt: item.addedAt, expiresAt: item.expiresAt)
    }
}
