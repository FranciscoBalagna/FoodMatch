import Foundation
import SwiftData
import FoodMatchDomain

@ModelActor
actor SwiftDataPantryRepository: PantryRepository {
    func current() async throws -> PantryState {
        try currentEntity().toDomain()
    }

    func update(_ state: PantryState) async throws {
        let entity = try currentEntity()
        entity.activeIngredientIds = state.activeIngredientIds
        entity.frozenIngredientIds = state.frozenIngredientIds
        entity.lastUpdated = .now
        try modelContext.save()
    }

    func moveToFreezer(ingredientId: String) async throws {
        let entity = try currentEntity()
        entity.activeIngredientIds.removeAll { $0 == ingredientId }
        if !entity.frozenIngredientIds.contains(ingredientId) {
            entity.frozenIngredientIds.append(ingredientId)
        }
        entity.lastUpdated = .now
        try modelContext.save()
    }

    func moveToActive(ingredientId: String) async throws {
        let entity = try currentEntity()
        entity.frozenIngredientIds.removeAll { $0 == ingredientId }
        if !entity.activeIngredientIds.contains(ingredientId) {
            entity.activeIngredientIds.append(ingredientId)
        }
        entity.lastUpdated = .now
        try modelContext.save()
    }

    func remove(ingredientId: String) async throws {
        let entity = try currentEntity()
        entity.activeIngredientIds.removeAll { $0 == ingredientId }
        entity.frozenIngredientIds.removeAll { $0 == ingredientId }
        entity.lastUpdated = .now
        try modelContext.save()
    }

    /// Patrón singleton de fila: si no existe, se crea vacía en el primer acceso.
    private func currentEntity() throws -> PantryStateEntity {
        var descriptor = FetchDescriptor<PantryStateEntity>()
        descriptor.fetchLimit = 1
        if let existing = try modelContext.fetch(descriptor).first {
            return existing
        }
        let fresh = PantryStateEntity(activeIngredientIds: [], frozenIngredientIds: [], lastUpdated: .now)
        modelContext.insert(fresh)
        return fresh
    }
}
