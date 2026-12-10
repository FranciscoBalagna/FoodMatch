import Foundation
import SwiftData

/// Primera versión del esquema. Los `@Model` se definen dentro de esta enumeración (en una extensión por
/// fichero) y el resto del módulo los usa a través de un `typealias`. Así, cuando llegue una V2, la V1 queda
/// congelada tal cual y solo cambian los alias. Cualquier cambio en un `@Model` crea una versión nueva y una
/// etapa en `FoodMatchMigrationPlan`, en lugar de editar esta.
///
/// Todos los modelos son compatibles con CloudKit (Fase 5): sin `@Attribute(.unique)` y con todas las
/// propiedades opcionales o con valor por defecto. La unicidad del `id` la garantizan los repositorios
/// (buscar antes de insertar), no la base de datos. Ver ADR 0006.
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
