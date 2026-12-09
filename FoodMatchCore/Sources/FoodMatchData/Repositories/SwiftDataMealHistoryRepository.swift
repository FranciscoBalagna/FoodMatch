import Foundation
import SwiftData
import FoodMatchDomain

@ModelActor
actor SwiftDataMealHistoryRepository: MealHistoryRepository {
    func record(recipeId: String, at date: Date) async throws {
        modelContext.insert(MealHistoryEntryEntity(id: UUID().uuidString, recipeId: recipeId, selectedAt: date))
        try modelContext.save()
    }

    func lastSelection(forRecipeId recipeId: String) async throws -> Date? {
        var descriptor = FetchDescriptor<MealHistoryEntryEntity>(
            predicate: #Predicate<MealHistoryEntryEntity> { entry in entry.recipeId == recipeId },
            sortBy: [SortDescriptor(\.selectedAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first?.selectedAt
    }

    func entries(since date: Date) async throws -> [MealHistoryEntry] {
        let descriptor = FetchDescriptor<MealHistoryEntryEntity>(
            predicate: #Predicate<MealHistoryEntryEntity> { entry in entry.selectedAt >= date }
        )
        return try modelContext.fetch(descriptor).map { $0.toDomain() }
    }
}
