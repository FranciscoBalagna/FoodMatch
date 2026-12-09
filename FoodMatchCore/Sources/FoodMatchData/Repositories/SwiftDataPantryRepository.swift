import Foundation
import SwiftData
import FoodMatchDomain

@ModelActor
actor SwiftDataPantryRepository: PantryRepository {
    func current() async throws -> PantryState {
        let descriptor = FetchDescriptor<PantryItemEntity>(sortBy: [SortDescriptor(\.addedAt)])
        return PantryState(items: try modelContext.fetch(descriptor).map { $0.toDomain() })
    }

    func add(_ item: PantryItem) async throws {
        modelContext.insert(PantryItemEntity.fromDomain(item))
        try modelContext.save()
    }

    func update(_ item: PantryItem) async throws {
        try entity(id: item.id).update(from: item)
        try modelContext.save()
    }

    func moveToFreezer(itemId: String) async throws {
        // La fecha se conserva, pero el dominio la ignora mientras está congelado.
        try entity(id: itemId).location = StorageLocation.freezer.rawValue
        try modelContext.save()
    }

    func moveToFridge(itemId: String, expiresAt: Date?) async throws {
        let entity = try entity(id: itemId)
        entity.location = StorageLocation.fridge.rawValue
        entity.expiresAt = expiresAt
        try modelContext.save()
    }

    func remove(itemId: String) async throws {
        guard let existing = try fetchEntity(id: itemId) else { return }
        modelContext.delete(existing)
        try modelContext.save()
    }

    private func fetchEntity(id: String) throws -> PantryItemEntity? {
        let targetId = id
        var descriptor = FetchDescriptor<PantryItemEntity>(
            predicate: #Predicate<PantryItemEntity> { entity in entity.id == targetId }
        )
        descriptor.fetchLimit = 1
        return try modelContext.fetch(descriptor).first
    }

    private func entity(id: String) throws -> PantryItemEntity {
        guard let entity = try fetchEntity(id: id) else { throw PantryError.itemNotFound(id: id) }
        return entity
    }
}
