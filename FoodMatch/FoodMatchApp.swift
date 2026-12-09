import SwiftUI
import SwiftData
import FoodMatchData

@main
struct FoodMatchApp: App {
    let modelContainer: ModelContainer = {
        do {
            return try FoodMatchPersistence.makeContainer()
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
