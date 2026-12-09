import Foundation

public protocol MealHistoryRepository: Sendable {
    func record(recipeId: String, at date: Date) async throws
    func lastSelection(forRecipeId recipeId: String) async throws -> Date?
    func entries(since date: Date) async throws -> [MealHistoryEntry]
}

extension MealHistoryRepository {
    public func record(recipeId: String) async throws {
        try await record(recipeId: recipeId, at: .now)
    }
}
