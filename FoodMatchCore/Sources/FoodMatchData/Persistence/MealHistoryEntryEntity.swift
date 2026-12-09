import Foundation
import SwiftData
import FoodMatchDomain

@Model
final class MealHistoryEntryEntity {
    @Attribute(.unique) var id: String
    var recipeId: String
    var selectedAt: Date

    init(id: String, recipeId: String, selectedAt: Date) {
        self.id = id
        self.recipeId = recipeId
        self.selectedAt = selectedAt
    }
}

extension MealHistoryEntryEntity {
    func toDomain() -> MealHistoryEntry {
        MealHistoryEntry(id: id, recipeId: recipeId, selectedAt: selectedAt)
    }
}
