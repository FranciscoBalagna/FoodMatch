import Foundation
import FoodMatchDomain

/// Guarda los hechos de primera ejecución en `UserDefaults`: no son datos del usuario ni se sincronizan.
public struct UserDefaultsOnboardingStateRepository: OnboardingStateRepository {
    private static let catalogSeededKey = "onboarding.catalogSeeded"
    private static let recipesSeededKey = "onboarding.recipesSeeded"
    private let suiteName: String?

    /// - Parameter suiteName: `nil` para `UserDefaults.standard`; otro valor para aislar previews o tests.
    public init(suiteName: String? = nil) {
        self.suiteName = suiteName
    }

    private var defaults: UserDefaults {
        suiteName.flatMap(UserDefaults.init(suiteName:)) ?? .standard
    }

    public func hasSeededCatalog() async -> Bool {
        defaults.bool(forKey: Self.catalogSeededKey)
    }

    public func markCatalogSeeded() async {
        defaults.set(true, forKey: Self.catalogSeededKey)
    }

    public func hasSeededRecipes() async -> Bool {
        defaults.bool(forKey: Self.recipesSeededKey)
    }

    public func markRecipesSeeded() async {
        defaults.set(true, forKey: Self.recipesSeededKey)
    }
}
