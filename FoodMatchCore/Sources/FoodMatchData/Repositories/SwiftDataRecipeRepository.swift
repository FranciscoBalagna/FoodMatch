import Foundation
import SwiftData
import FoodMatchDomain

@ModelActor
actor SwiftDataRecipeRepository: RecipeRepository {
    func fetchAll() async throws -> [Recipe] {
        let descriptor = FetchDescriptor<RecipeEntity>(sortBy: [SortDescriptor(\.name)])
        return try modelContext.fetch(descriptor).map { $0.toDomain() }
    }

    func fetch(id: String) async throws -> Recipe? {
        let targetId = id
        var descriptor = FetchDescriptor<RecipeEntity>(
            predicate: #Predicate<RecipeEntity> { entity in entity.id == targetId }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first?.toDomain()
    }

    func upsert(_ recipe: Recipe) async throws {
        let targetId = recipe.id
        let descriptor = FetchDescriptor<RecipeEntity>(
            predicate: #Predicate<RecipeEntity> { entity in entity.id == targetId }
        )
        if let existing = try modelContext.fetch(descriptor).first {
            existing.update(from: recipe)
        } else {
            modelContext.insert(RecipeEntity.fromDomain(recipe))
        }
        try modelContext.save()
    }
}
