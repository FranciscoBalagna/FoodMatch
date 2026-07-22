import Foundation

struct PantryState: Codable, Equatable, Sendable {
    var activeIngredientIds: [String]
    var frozenIngredientIds: [String]
    var lastUpdated: Date

    static var empty: PantryState {
        PantryState(activeIngredientIds: [], frozenIngredientIds: [], lastUpdated: .now)
    }
}
