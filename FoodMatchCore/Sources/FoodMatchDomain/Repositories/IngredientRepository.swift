import Foundation

public protocol IngredientRepository: Sendable {
    func fetchAll() async throws -> [Ingredient]
    func fetch(byIds ids: [String]) async throws -> [Ingredient]
    func upsert(_ ingredient: Ingredient) async throws
    func delete(id: String) async throws
    /// Removes the ingredient's pantry units and then deletes the ingredient, or archives it when
    /// `archive` is true, as one operation: if any step fails, nothing is changed (ADR 0010).
    func remove(id: String, archive: Bool) async throws
}
