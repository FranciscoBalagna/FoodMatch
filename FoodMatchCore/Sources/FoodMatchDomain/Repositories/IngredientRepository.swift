import Foundation

public protocol IngredientRepository: Sendable {
    func fetchAll() async throws -> [Ingredient]
    func fetch(byIds ids: [String]) async throws -> [Ingredient]
    func upsert(_ ingredient: Ingredient) async throws
    func delete(id: String) async throws
}
