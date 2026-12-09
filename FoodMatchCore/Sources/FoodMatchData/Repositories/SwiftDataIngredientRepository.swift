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
}
