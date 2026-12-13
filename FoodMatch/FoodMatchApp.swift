import SwiftUI
import SwiftData
import OSLog
import FoodMatchData

@main
struct FoodMatchApp: App {
    @State private var launch = AppLaunch.start()

    var body: some Scene {
        WindowGroup {
            switch launch {
            case .ready(let dependencies):
                RootView(dependencies: dependencies)
            case .failed:
                StartupErrorView { launch = AppLaunch.start() }
            }
        }
    }
}

/// Result of opening the database at launch. A failure shows `StartupErrorView` instead of crashing,
/// so the user can try again and the error is logged for diagnosis.
@MainActor
enum AppLaunch {
    case ready(AppDependencies)
    case failed

    private static let logger = Logger(subsystem: "FoodMatch", category: "launch")

    static func start(makeContainer: () throws -> ModelContainer = { try FoodMatchPersistence.makeContainer() }) -> AppLaunch {
        do {
            return .ready(AppDependencies(modelContainer: try makeContainer()))
        } catch {
            logger.error("Could not create the ModelContainer: \(String(describing: error), privacy: .public)")
            return .failed
        }
    }
}
