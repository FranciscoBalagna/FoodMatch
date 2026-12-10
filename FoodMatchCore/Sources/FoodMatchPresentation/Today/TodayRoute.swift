import Foundation

/// Screens that can be pushed on the "Today" tab's navigation stack.
public enum TodayRoute: Hashable, Sendable {
    case recipeDetail(recipeId: String)
}
