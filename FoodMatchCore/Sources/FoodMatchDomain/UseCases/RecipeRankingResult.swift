import Foundation

public struct RecipeRankingResult: Identifiable, Sendable {
    public var id: String { recipe.id }
    public let recipe: Recipe
    public let score: Double                    // 0...1, ya ponderado
    public let matchPercentage: Double          // 0...1, informativo para la UI
    public let missingIngredientIds: [String]   // para pintar "te faltan 2 ingredientes"
    public let isFullyAvailable: Bool
}
