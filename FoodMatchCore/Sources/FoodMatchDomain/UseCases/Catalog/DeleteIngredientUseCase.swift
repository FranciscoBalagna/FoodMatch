import Foundation

public enum IngredientDeletionResult: Equatable, Sendable {
    /// No recipe used it: it is gone from the catalogue.
    case deleted
    /// Some recipes use it: it is hidden from the catalogue, and those recipes stay intact.
    case archived(recipeCount: Int)
}

/// Removes an ingredient from the catalogue without leaving orphan ids behind (ADR 0010).
/// Its pantry units are always removed; the ingredient itself is archived if a recipe still needs it.
public struct DeleteIngredientUseCase: Sendable {
    private let ingredientRepository: any IngredientRepository
    private let recipeRepository: any RecipeRepository
    private let pantryRepository: any PantryRepository

    public init(
        ingredientRepository: any IngredientRepository,
        recipeRepository: any RecipeRepository,
        pantryRepository: any PantryRepository
    ) {
        self.ingredientRepository = ingredientRepository
        self.recipeRepository = recipeRepository
        self.pantryRepository = pantryRepository
    }

    @discardableResult
    public func execute(ingredientId: String) async throws -> IngredientDeletionResult {
        guard let ingredient = try await ingredientRepository.fetch(byIds: [ingredientId]).first else {
            throw IngredientError.notFound(id: ingredientId)
        }

        for item in try await pantryRepository.current().items where item.ingredientId == ingredientId {
            try await pantryRepository.remove(itemId: item.id)
        }

        let recipeCount = try await recipeRepository.fetchAll().filter { $0.ingredientIds.contains(ingredientId) }.count
        guard recipeCount > 0 else {
            try await ingredientRepository.delete(id: ingredientId)
            return .deleted
        }
        try await ingredientRepository.upsert(ingredient.withArchived(true))
        return .archived(recipeCount: recipeCount)
    }
}
