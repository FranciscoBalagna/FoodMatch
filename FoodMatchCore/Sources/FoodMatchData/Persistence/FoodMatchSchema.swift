import Foundation
import SwiftData

/// Primera versión del esquema. Cualquier cambio en un `@Model` crea una versión nueva
/// y una etapa en `FoodMatchMigrationPlan`, en lugar de editar esta. Ver ADR 0006.
enum FoodMatchSchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)

    static var models: [any PersistentModel.Type] {
        [
            IngredientEntity.self,
            RecipeEntity.self,
            PantryItemEntity.self,
            MealHistoryEntryEntity.self
        ]
    }
}

/// Sin etapas todavía: no hay ninguna versión publicada de la que migrar.
enum FoodMatchMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [FoodMatchSchemaV1.self]
    }

    static var stages: [MigrationStage] {
        []
    }
}
