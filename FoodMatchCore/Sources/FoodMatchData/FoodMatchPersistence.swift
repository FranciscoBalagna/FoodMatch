import Foundation
import SwiftData
import FoodMatchDomain

/// Punto de entrada público de la capa de datos. La app solo ve esto: los modelos `@Model`
/// y los repositorios concretos son internos al módulo.
public enum FoodMatchPersistence {
    /// Crea el `ModelContainer` con todos los modelos de la app.
    /// - Parameter inMemory: `true` para previews y tests (no toca disco).
    public static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema([
            IngredientEntity.self,
            RecipeEntity.self,
            PantryStateEntity.self,
            MealHistoryEntryEntity.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: inMemory)
        return try ModelContainer(for: schema, configurations: [configuration])
    }
}

/// Repositorios SwiftData expuestos como protocolos de dominio.
public struct SwiftDataRepositories: Sendable {
    public let ingredients: any IngredientRepository
    public let recipes: any RecipeRepository
    public let pantry: any PantryRepository
    public let mealHistory: any MealHistoryRepository

    public init(modelContainer: ModelContainer) {
        ingredients = SwiftDataIngredientRepository(modelContainer: modelContainer)
        recipes = SwiftDataRecipeRepository(modelContainer: modelContainer)
        pantry = SwiftDataPantryRepository(modelContainer: modelContainer)
        mealHistory = SwiftDataMealHistoryRepository(modelContainer: modelContainer)
    }
}
