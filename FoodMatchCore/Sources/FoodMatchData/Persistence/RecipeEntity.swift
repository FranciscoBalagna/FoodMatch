import Foundation
import SwiftData
import FoodMatchDomain

extension FoodMatchSchemaV1 {
    @Model
    final class RecipeEntity {
        var id: String = ""
        var name: String = ""
        var photoUri: String?
        var url: String?
        var ingredientIds: [String] = []
        var category: String = ""
        var lazinessLevel: Int = 1
        var isFreezerFriendly: Bool = false

        init(id: String, name: String, photoUri: String?, url: String?, ingredientIds: [String],
             category: String, lazinessLevel: Int, isFreezerFriendly: Bool) {
            self.id = id
            self.name = name
            self.photoUri = photoUri
            self.url = url
            self.ingredientIds = ingredientIds
            self.category = category
            self.lazinessLevel = lazinessLevel
            self.isFreezerFriendly = isFreezerFriendly
        }

        func update(from recipe: Recipe) {
            name = recipe.name
            photoUri = recipe.photoUri
            url = recipe.url
            ingredientIds = recipe.ingredientIds
            category = recipe.category
            lazinessLevel = recipe.lazinessLevel
            isFreezerFriendly = recipe.isFreezerFriendly
        }
    }
}

typealias RecipeEntity = FoodMatchSchemaV1.RecipeEntity

extension RecipeEntity {
    func toDomain() -> Recipe {
        Recipe(id: id, name: name, photoUri: photoUri, url: url, ingredientIds: ingredientIds,
               category: category, lazinessLevel: lazinessLevel, isFreezerFriendly: isFreezerFriendly)
    }

    static func fromDomain(_ recipe: Recipe) -> RecipeEntity {
        RecipeEntity(id: recipe.id, name: recipe.name, photoUri: recipe.photoUri, url: recipe.url,
                     ingredientIds: recipe.ingredientIds, category: recipe.category,
                     lazinessLevel: recipe.lazinessLevel, isFreezerFriendly: recipe.isFreezerFriendly)
    }
}
