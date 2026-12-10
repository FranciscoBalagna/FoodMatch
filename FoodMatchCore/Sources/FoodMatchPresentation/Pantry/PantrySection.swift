import Foundation
import FoodMatchDomain

/// Sections of the fridge list, from most to least urgent. Thresholds come from `ExpirationStatus`,
/// which matches the urgency scorer: what the user sees on top is what the ranking tries to rescue.
public enum PantrySection: Int, CaseIterable, Identifiable, Sendable {
    case expired
    case useNow
    case thisWeek
    case later
    case noDate

    public enum Tone: Sendable {
        case critical, warning, neutral
    }

    public var id: Int { rawValue }

    /// `nil` for frozen items: the freezer has no sections.
    public init?(status: ExpirationStatus) {
        switch status {
        case .expired: self = .expired
        case .urgent: self = .useNow
        case .soon: self = .thisWeek
        case .fresh: self = .later
        case .unknown: self = .noDate
        case .frozen: return nil
        }
    }

    public var title: String {
        switch self {
        case .expired: "Caducado"
        case .useNow: "Úsalo ya"
        case .thisWeek: "Esta semana"
        case .later: "Más adelante"
        case .noDate: "Sin fecha"
        }
    }

    /// SF Symbol shown next to the title. Colour is never the only signal.
    public var systemImage: String? {
        switch self {
        case .expired: "exclamationmark.triangle.fill"
        case .useNow: "clock.badge.exclamationmark"
        case .thisWeek: "clock"
        case .later: nil
        case .noDate: "questionmark.circle"
        }
    }

    public var footer: String? {
        self == .expired ? "No cuenta para las recetas. Quítalo cuando lo tires." : nil
    }

    public var tone: Tone {
        switch self {
        case .expired, .useNow: .critical
        case .thisWeek: .warning
        case .later, .noDate: .neutral
        }
    }
}
