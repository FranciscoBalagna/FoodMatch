import Foundation

/// Contexto inmutable calculado UNA vez por receta y compartido entre todas las estrategias
/// (evita recalcular matchPercentage, ids activos, etc. cuatro veces).
public struct RecipeScoringContext: Sendable {
    public let recipe: Recipe
    public let ingredientsById: [String: Ingredient]
    public let activeIds: Set<String>      // SIEMPRE solo nevera — es la base de la urgencia
    public let matchPercentage: Double     // 0...1, ya resuelto según timingPreference
    public let lastSelectedAt: Date?
    public let now: Date

    public init(recipe: Recipe, ingredientsById: [String: Ingredient], activeIds: Set<String>,
                matchPercentage: Double, lastSelectedAt: Date?, now: Date) {
        self.recipe = recipe
        self.ingredientsById = ingredientsById
        self.activeIds = activeIds
        self.matchPercentage = matchPercentage
        self.lastSelectedAt = lastSelectedAt
        self.now = now
    }
}
