import Foundation

/// Contexto inmutable calculado UNA vez por receta y compartido entre todas las estrategias
/// (evita recalcular matchPercentage, ids activos, etc. cuatro veces).
public struct RecipeScoringContext: Sendable {
    public let recipe: Recipe
    public let ingredientsById: [String: Ingredient]
    public let activeIds: Set<String>      // SIEMPRE solo nevera y sin caducados — es la base de la urgencia
    /// Lo que cuenta como disponible según NOW (nevera) o TOMORROW (nevera y congelador).
    public let availableIds: Set<String>
    /// Caducidad más cercana de cada ingrediente activo que tiene fecha.
    public let fridgeExpirationByIngredientId: [String: Date]
    public let matchPercentage: Double     // 0...1, ya resuelto según timingPreference
    public let lastSelectedAt: Date?
    public let now: Date
    public let calendar: Calendar

    /// - Parameter availableIds: `nil` means the same as `activeIds` (NOW).
    public init(recipe: Recipe, ingredientsById: [String: Ingredient], activeIds: Set<String>,
                availableIds: Set<String>? = nil,
                fridgeExpirationByIngredientId: [String: Date] = [:],
                matchPercentage: Double, lastSelectedAt: Date?, now: Date, calendar: Calendar) {
        self.recipe = recipe
        self.ingredientsById = ingredientsById
        self.activeIds = activeIds
        self.availableIds = availableIds ?? activeIds
        self.fridgeExpirationByIngredientId = fridgeExpirationByIngredientId
        self.matchPercentage = matchPercentage
        self.lastSelectedAt = lastSelectedAt
        self.now = now
        self.calendar = calendar
    }

    /// Días de calendario desde hoy hasta `date` (0 = hoy).
    public func daysUntil(_ date: Date) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: date)).day ?? 0
    }
}
