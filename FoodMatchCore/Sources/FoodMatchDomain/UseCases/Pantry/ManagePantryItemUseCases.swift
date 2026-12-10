import Foundation

/// Quita una unidad de la despensa (se ha usado o se ha tirado).
public struct RemovePantryItemUseCase: Sendable {
    private let pantryRepository: any PantryRepository

    public init(pantryRepository: any PantryRepository) {
        self.pantryRepository = pantryRepository
    }

    public func execute(itemId: String) async throws {
        try await pantryRepository.remove(itemId: itemId)
    }
}

/// Corrige la fecha de caducidad de una unidad, p. ej. la estimada al añadirla. `nil` la deja sin fecha.
public struct UpdatePantryItemExpirationUseCase: Sendable {
    private let pantryRepository: any PantryRepository

    public init(pantryRepository: any PantryRepository) {
        self.pantryRepository = pantryRepository
    }

    @discardableResult
    public func execute(itemId: String, expiresAt: Date?) async throws -> PantryItem {
        guard var item = try await pantryRepository.current().items.first(where: { $0.id == itemId }) else {
            throw PantryError.itemNotFound(id: itemId)
        }
        item.expiresAt = expiresAt
        try await pantryRepository.update(item)
        return item
    }
}

/// Mueve una unidad entre nevera y congelador.
public struct MovePantryItemUseCase: Sendable {
    private let pantryRepository: any PantryRepository

    public init(pantryRepository: any PantryRepository) {
        self.pantryRepository = pantryRepository
    }

    /// Congelar conserva la fecha, pero deja de contar mientras está en el congelador.
    public func freeze(itemId: String) async throws {
        try await pantryRepository.moveToFreezer(itemId: itemId)
    }

    /// Lo descongelado ya no sigue la fecha del envase: el usuario indica una nueva, o ninguna.
    public func thaw(itemId: String, expiresAt: Date?) async throws {
        try await pantryRepository.moveToFridge(itemId: itemId, expiresAt: expiresAt)
    }
}
