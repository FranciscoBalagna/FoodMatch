import Foundation

public struct PantryState: Codable, Equatable, Sendable {
    public var activeIngredientIds: [String]
    public var frozenIngredientIds: [String]
    public var lastUpdated: Date

    public init(activeIngredientIds: [String], frozenIngredientIds: [String], lastUpdated: Date) {
        self.activeIngredientIds = activeIngredientIds
        self.frozenIngredientIds = frozenIngredientIds
        self.lastUpdated = lastUpdated
    }

    public static var empty: PantryState {
        PantryState(activeIngredientIds: [], frozenIngredientIds: [], lastUpdated: .now)
    }
}
