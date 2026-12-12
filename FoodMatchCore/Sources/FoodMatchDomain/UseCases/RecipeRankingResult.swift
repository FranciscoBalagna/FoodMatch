import Foundation

public struct RecipeRankingResult: Identifiable, Sendable {
    public var id: String { recipe.id }
    public let recipe: Recipe
    public let score: Double                    // 0...1, ya ponderado
    public let matchPercentage: Double          // 0...1, informativo para la UI
    public let missingIngredientIds: [String]   // lo que no hay en casa (lo congelado va en ingredientIdsToThaw)
    /// Lo que solo está en el congelador y hay que descongelar antes de cocinar.
    public let ingredientIdsToThaw: [String]
    /// Se puede cocinar ya: no falta nada y, para comer ahora, no hay que descongelar nada.
    public let isFullyAvailable: Bool
    /// Grupo de la receta en el orden de «Hoy» (ADR 0011): 0, se puede hacer ya; 1, hay que descongelar
    /// (solo para comer ahora); 2, falta 1 ingrediente; 3, faltan 2; 4, faltan 3; 5, faltan 4 o más.
    public let availabilityTier: Int
    /// Por qué ha quedado en esta posición, de lo que más aportó a lo que menos (ADR 0009).
    public let reasons: [RankingReason]
    /// Los ingredientes de la receta, en su orden y con nombre, para la carta y el detalle (ADR 0012).
    /// Un id sin ficha en el catálogo no se puede nombrar y no aparece aquí.
    public let ingredients: [ReasonIngredient]

    public init(recipe: Recipe, score: Double, matchPercentage: Double, missingIngredientIds: [String],
                ingredientIdsToThaw: [String] = [], isFullyAvailable: Bool, availabilityTier: Int = 0,
                reasons: [RankingReason] = [], ingredients: [ReasonIngredient] = []) {
        self.recipe = recipe
        self.score = score
        self.matchPercentage = matchPercentage
        self.missingIngredientIds = missingIngredientIds
        self.ingredientIdsToThaw = ingredientIdsToThaw
        self.isFullyAvailable = isFullyAvailable
        self.availabilityTier = availabilityTier
        self.reasons = reasons
        self.ingredients = ingredients
    }
}
