import Foundation

public enum IngredientDeletionResult: Equatable, Sendable {
    /// No recipe used it: it is gone from the catalogue.
    case deleted
    /// Some recipes use it: it is hidden from the catalogue, and those recipes stay intact.
    case archived(recipeCount: Int)
}

/// Removes an ingredient from the catalogue without leaving orphan ids behind (ADR 0010).
/// Its pantry units are always removed; the ingredient itself is archived if a recipe still needs it.
/// Everything is read first and written in one repository call, so a failure leaves nothing half done.
public struct DeleteIngredientUseCase: Sendable {
    private let ingredientRepository: any IngredientRepository
    private let recipeRepository: any RecipeRepository

    public init(
        ingredientRepository: any IngredientRepository,
        recipeRepository: any RecipeRepository
    ) {
        self.ingredientRepository = ingredientRepository
        self.recipeRepository = recipeRepository
    }

    @discardableResult
    public func execute(ingredientId: String) async throws -> IngredientDeletionResult {
        guard try await !ingredientRepository.fetch(byIds: [ingredientId]).isEmpty else {
            throw IngredientError.notFound(id: ingredientId)
        }

        let recipeCount = try await recipeRepository.fetchAll().filter { $0.ingredientIds.contains(ingredientId) }.count
        try await ingredientRepository.remove(id: ingredientId, archive: recipeCount > 0)
        return recipeCount > 0 ? .archived(recipeCount: recipeCount) : .deleted
    }
}
