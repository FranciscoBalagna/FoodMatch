struct RecipeRankingResult: Identifiable, Sendable {
    var id: String { recipe.id }
    let recipe: Recipe
    let score: Double                    // 0...1, ya ponderado
    let matchPercentage: Double          // 0...1, informativo para la UI
    let missingIngredientIds: [String]   // para pintar "te faltan 2 ingredientes"
    let isFullyAvailable: Bool
}
