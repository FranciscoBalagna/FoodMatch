import SwiftUI
import SwiftData
import FoodMatchData

@main
struct FoodMatchApp: App {
    private let dependencies: AppDependencies

    init() {
        do {
            dependencies = AppDependencies(modelContainer: try FoodMatchPersistence.makeContainer())
        } catch {
            fatalError("Could not create the ModelContainer: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView(dependencies: dependencies)
        }
    }
}
