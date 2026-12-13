import Foundation

/// Estado de caducidad de una unidad tal y como lo verá el usuario en la despensa.
/// Los umbrales coinciden con los de `UrgencyScorer` (urgencia máxima a 1 día, nula a partir de 7).
public enum ExpirationStatus: Equatable, Sendable {
    case expired
    /// Caduca hoy o mañana.
    case urgent
    /// Caduca en 2 a 6 días.
    case soon
    /// Caduca dentro de 7 días o más.
    case fresh
    /// En nevera, sin fecha conocida.
    case unknown
    /// En el congelador: su fecha no cuenta.
    case frozen

    public static let urgentDays = 1
    public static let freshDays = 7

    public init(item: PantryItem, now: Date, calendar: Calendar) {
        guard item.location == .fridge else {
            self = .frozen
            return
        }
        guard let days = item.daysUntilExpiration(asOf: now, calendar: calendar) else {
            self = .unknown
            return
        }
        switch days {
        case ..<0: self = .expired
        case ...Self.urgentDays: self = .urgent
        case ..<Self.freshDays: self = .soon
        default: self = .fresh
        }
    }
}
