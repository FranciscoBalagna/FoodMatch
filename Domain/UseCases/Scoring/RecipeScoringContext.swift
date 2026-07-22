import Foundation

/// Contexto inmutable calculado UNA vez por receta y compartido entre todas las estrategias
/// (evita recalcular matchPercentage, ids activos, etc. cuatro veces).
struct RecipeScoringContext: Sendable {
    let recipe: Recipe
    let ingredientsById: [String: Ingredient]
    let activeIds: Set<String>      // SIEMPRE solo nevera — es la base de la urgencia
    let matchPercentage: Double     // 0...1, ya resuelto según timingPreference
    let lastSelectedAt: Date?
    let now: Date
}
