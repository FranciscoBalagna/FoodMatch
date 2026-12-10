import Foundation

/// Screens that can be pushed on the "Pantry" tab's navigation stack.
/// Short actions (add an item, fix a date, thaw) are sheets, not routes (ADR 0008).
public enum PantryRoute: Hashable, Sendable {
    case itemDetail(itemId: String)
}
