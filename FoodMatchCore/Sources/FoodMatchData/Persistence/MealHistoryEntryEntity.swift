import Foundation
import SwiftData
import FoodMatchDomain

extension FoodMatchSchemaV1 {
    @Model
    final class MealHistoryEntryEntity {
        var id: String = ""
        var recipeId: String = ""
        var selectedAt: Date = Date.distantPast

        init(id: String, recipeId: String, selectedAt: Date) {
            self.id = id
            self.recipeId = recipeId
            self.selectedAt = selectedAt
        }
    }
}

typealias MealHistoryEntryEntity = FoodMatchSchemaV1.MealHistoryEntryEntity

extension MealHistoryEntryEntity {
    func toDomain() -> MealHistoryEntry {
        MealHistoryEntry(id: id, recipeId: recipeId, selectedAt: selectedAt)
    }
}
