import Foundation

public protocol PantryRepository: Sendable {
    func current() async throws -> PantryState
    func add(_ item: PantryItem) async throws
    /// Sustituye una unidad guardada, p. ej. cuando el usuario corrige su fecha de caducidad.
    /// Lanza `PantryError.itemNotFound` si la unidad no existe.
    func update(_ item: PantryItem) async throws
    func moveToFreezer(itemId: String) async throws
    /// Lo descongelado ya no sigue la fecha del envase: quien llama indica una nueva (o ninguna).
    func moveToFridge(itemId: String, expiresAt: Date?) async throws
    func remove(itemId: String) async throws
}
