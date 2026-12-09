import Foundation
import SwiftData
import FoodMatchDomain

/// Solo existe UNA fila en toda la app (patrón singleton de fila). Ver SwiftDataPantryRepository.
@Model
final class PantryStateEntity {
    var activeIngredientIds: [String]
    var frozenIngredientIds: [String]
    var lastUpdated: Date

    init(activeIngredientIds: [String], frozenIngredientIds: [String], lastUpdated: Date) {
        self.activeIngredientIds = activeIngredientIds
        self.frozenIngredientIds = frozenIngredientIds
        self.lastUpdated = lastUpdated
    }
}

extension PantryStateEntity {
    func toDomain() -> PantryState {
        PantryState(activeIngredientIds: activeIngredientIds, frozenIngredientIds: frozenIngredientIds, lastUpdated: lastUpdated)
    }
}
