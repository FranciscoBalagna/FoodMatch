import Foundation
import SwiftData
import FoodMatchDomain

@ModelActor
actor SwiftDataIngredientRepository: IngredientRepository {
    func fetchAll() async throws -> [Ingredient] {
        let descriptor = FetchDescriptor<IngredientEntity>(sortBy: [SortDescriptor(\.name)])
        return try modelContext.fetch(descriptor).map { $0.toDomain() }
    }

    func fetch(byIds ids: [String]) async throws -> [Ingredient] {
        let idSet = Set(ids)
        let descriptor = FetchDescriptor<IngredientEntity>(
            predicate: #Predicate<IngredientEntity> { ingredient in idSet.contains(ingredient.id) }
        )
        return try modelContext.fetch(descriptor).map { $0.toDomain() }
    }

    func upsert(_ ingredient: Ingredient) async throws {
        let targetId = ingredient.id
        let descriptor = FetchDescriptor<IngredientEntity>(
            predicate: #Predicate<IngredientEntity> { entity in entity.id == targetId }
        )
        if let existing = try modelContext.fetch(descriptor).first {
            existing.update(from: ingredient)
        } else {
            modelContext.insert(IngredientEntity.fromDomain(ingredient))
        }
        try modelContext.save()
    }

    func delete(id: String) async throws {
        let targetId = id
        let descriptor = FetchDescriptor<IngredientEntity>(
            predicate: #Predicate<IngredientEntity> { entity in entity.id == targetId }
        )
        if let existing = try modelContext.fetch(descriptor).first {
            modelContext.delete(existing)
            try modelContext.save()
        }
    }

    func remove(id: String, archive: Bool) async throws {
        let targetId = id
        do {
            let units = try modelContext.fetch(FetchDescriptor<PantryItemEntity>(
                predicate: #Predicate<PantryItemEntity> { unit in unit.ingredientId == targetId }
            ))
            for unit in units { modelContext.delete(unit) }
            let descriptor = FetchDescriptor<IngredientEntity>(
                predicate: #Predicate<IngredientEntity> { entity in entity.id == targetId }
            )
            if let existing = try modelContext.fetch(descriptor).first {
                if archive {
                    existing.isArchived = true
                } else {
                    modelContext.delete(existing)
                }
            }
            // A single save: the pantry and the catalogue change together or not at all.
            try modelContext.save()
        } catch {
            // Drop the pending changes so a later save on this context does not apply half of them.
            modelContext.rollback()
            throw error
        }
    }
}
