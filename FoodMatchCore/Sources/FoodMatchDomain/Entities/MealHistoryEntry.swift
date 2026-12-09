import Foundation

public struct MealHistoryEntry: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let recipeId: String
    public let selectedAt: Date

    public init(id: String, recipeId: String, selectedAt: Date) {
        self.id = id
        self.recipeId = recipeId
        self.selectedAt = selectedAt
    }
}
