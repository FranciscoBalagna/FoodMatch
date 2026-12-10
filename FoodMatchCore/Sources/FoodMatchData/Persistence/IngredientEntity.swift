import Foundation
import SwiftData
import FoodMatchDomain

extension FoodMatchSchemaV1 {
    @Model
    final class IngredientEntity {
        var id: String = ""
        var name: String = ""
        var category: String = ""
        var expirationType: ExpirationType = ExpirationType.durable // Codable → SwiftData lo persiste de forma nativa
        var isFreezerFriendly: Bool = false
        var defaultShelfLifeDays: Int?

        init(id: String, name: String, category: String, expirationType: ExpirationType, isFreezerFriendly: Bool,
             defaultShelfLifeDays: Int?) {
            self.id = id
            self.name = name
            self.category = category
            self.expirationType = expirationType
            self.isFreezerFriendly = isFreezerFriendly
            self.defaultShelfLifeDays = defaultShelfLifeDays
        }

        func update(from ingredient: Ingredient) {
            name = ingredient.name
            category = ingredient.category
            expirationType = ingredient.expirationType
            isFreezerFriendly = ingredient.isFreezerFriendly
            defaultShelfLifeDays = ingredient.defaultShelfLifeDays
        }
    }
}

typealias IngredientEntity = FoodMatchSchemaV1.IngredientEntity

extension IngredientEntity {
    func toDomain() -> Ingredient {
        Ingredient(id: id, name: name, category: category, expirationType: expirationType,
                   isFreezerFriendly: isFreezerFriendly, defaultShelfLifeDays: defaultShelfLifeDays)
    }

    static func fromDomain(_ ingredient: Ingredient) -> IngredientEntity {
        IngredientEntity(id: ingredient.id, name: ingredient.name, category: ingredient.category,
                          expirationType: ingredient.expirationType, isFreezerFriendly: ingredient.isFreezerFriendly,
                          defaultShelfLifeDays: ingredient.defaultShelfLifeDays)
    }
}
