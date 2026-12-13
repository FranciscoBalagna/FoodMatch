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

    func remove(id: String, archive: Bool) async throws {
        try IngredientRemoval.remove(id: id, archive: archive, in: modelContext)
    }
}

/// The single write behind `remove(id:archive:)`, apart from the actor so tests can make the save fail
/// after every change is staged and check that `rollback()` leaves nothing half done.
enum IngredientRemoval {
    static func remove(
        id: String,
        archive: Bool,
        in context: ModelContext,
        save: (ModelContext) throws -> Void = { try $0.save() }
    ) throws {
        let targetId = id
        do {
            let units = try context.fetch(FetchDescriptor<PantryItemEntity>(
                predicate: #Predicate<PantryItemEntity> { unit in unit.ingredientId == targetId }
            ))
            for unit in units { context.delete(unit) }
            let descriptor = FetchDescriptor<IngredientEntity>(
                predicate: #Predicate<IngredientEntity> { entity in entity.id == targetId }
            )
            if let existing = try context.fetch(descriptor).first {
                if archive {
                    existing.isArchived = true
                } else {
                    context.delete(existing)
                }
            }
            // A single save: the pantry and the catalogue change together or not at all.
            try save(context)
        } catch {
            // Drop the pending changes so a later save on this context does not apply half of them.
            context.rollback()
            throw error
        }
    }
}
