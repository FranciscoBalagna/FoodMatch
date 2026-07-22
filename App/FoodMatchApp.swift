import SwiftUI
import SwiftData

@main
struct FoodMatchApp: App {
    let modelContainer: ModelContainer = {
        do {
            return try ModelContainer(for: IngredientEntity.self, RecipeEntity.self,
                                       PantryStateEntity.self, MealHistoryEntryEntity.self)
        } catch {
            fatalError("No se pudo crear el ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            Text("FoodMatch") // Fase 2: vista raíz + ViewModels sobre AppDependencies
        }
        .modelContainer(modelContainer)
    }
}
