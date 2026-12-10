import Foundation

/// Root tabs of the app (ADR 0008). Each tab owns its own navigation stack.
public enum AppTab: String, CaseIterable, Hashable, Sendable {
    case today
    case pantry
}
