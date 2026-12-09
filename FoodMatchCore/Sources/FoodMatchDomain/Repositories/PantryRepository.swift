import Foundation

public protocol PantryRepository: Sendable {
    func current() async throws -> PantryState
    func update(_ state: PantryState) async throws
    /// Mueve un ingrediente a congelador. Garantiza exclusión mutua: activo XOR congelado.
    func moveToFreezer(ingredientId: String) async throws
    func moveToActive(ingredientId: String) async throws
    func remove(ingredientId: String) async throws
}
