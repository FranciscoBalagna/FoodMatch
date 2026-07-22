import Foundation

struct MealHistoryEntry: Identifiable, Codable, Equatable, Sendable {
    let id: String
    let recipeId: String
    let selectedAt: Date
}
