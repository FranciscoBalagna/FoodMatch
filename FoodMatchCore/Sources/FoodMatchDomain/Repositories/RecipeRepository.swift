import Foundation

public protocol RecipeRepository: Sendable {
    func fetchAll() async throws -> [Recipe]
    func fetch(id: String) async throws -> Recipe?
    func upsert(_ recipe: Recipe) async throws
}
