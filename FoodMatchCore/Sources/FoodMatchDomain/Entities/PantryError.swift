import Foundation

public enum PantryError: Error, Equatable, Sendable {
    case unknownIngredient(id: String)
    case itemNotFound(id: String)
}
