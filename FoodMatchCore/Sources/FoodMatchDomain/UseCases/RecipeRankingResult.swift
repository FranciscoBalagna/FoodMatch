import Foundation

public struct RecipeRankingResult: Identifiable, Sendable {
    public var id: String { recipe.id }
    public let recipe: Recipe
    public let score: Double                    // 0...1, ya ponderado
    public let matchPercentage: Double          // 0...1, informativo para la UI
    public let missingIngredientIds: [String]   // para pintar "te faltan 2 ingredientes"
    public let isFullyAvailable: Bool
    /// Por qué ha quedado en esta posición, de lo que más aportó a lo que menos (ADR 0009).
    public let reasons: [RankingReason]

    public init(recipe: Recipe, score: Double, matchPercentage: Double, missingIngredientIds: [String],
                isFullyAvailable: Bool, reasons: [RankingReason] = []) {
        self.recipe = recipe
        self.score = score
        self.matchPercentage = matchPercentage
        self.missingIngredientIds = missingIngredientIds
        self.isFullyAvailable = isFullyAvailable
        self.reasons = reasons
    }
}
