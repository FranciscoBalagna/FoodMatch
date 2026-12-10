import Foundation
import FoodMatchDomain

/// Builds the user-facing texts of the pantry (relative expiration labels, short dates, accessibility
/// phrases) from the injected clock and calendar, so views never read `Date.now` (ADR 0004, ADR 0008).
public struct PantryFormatter: Sendable {
    private let now: @Sendable () -> Date
    private let calendar: Calendar

    /// Spanish month abbreviations. Fixed on purpose so labels are identical on every device and in tests.
    private static let months = ["ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic"]

    public init(now: @escaping @Sendable () -> Date, calendar: Calendar) {
        self.now = now
        self.calendar = calendar
    }

    /// "15 dic".
    public func shortDate(_ date: Date) -> String {
        let components = calendar.dateComponents([.day, .month], from: date)
        let month = Self.months[(components.month ?? 1) - 1]
        return "\(components.day ?? 1) \(month)"
    }

    /// Calendar days since `date` (0 = today).
    public func daysSince(_ date: Date) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now())).day ?? 0
    }

    /// Right-hand label of a row.
    public func expirationLabel(for detail: PantryItemDetail) -> String {
        if detail.item.location == .freezer {
            return frozenLabel(addedAt: detail.item.addedAt)
        }
        guard let days = detail.daysUntilExpiration, let expiresAt = detail.item.expiresAt else { return "Sin fecha" }
        switch days {
        case ..<(-1): return "Caducó hace \(-days) días"
        case -1: return "Caducó ayer"
        case 0: return "Caduca hoy"
        case 1: return "Caduca mañana"
        case 2...6: return "En \(days) días"
        default: return shortDate(expiresAt)
        }
    }

    /// Same information, phrased to be read aloud after the name and category.
    public func spokenExpiration(for detail: PantryItemDetail) -> String {
        if detail.item.location == .freezer {
            return frozenLabel(addedAt: detail.item.addedAt).lowercased()
        }
        guard let days = detail.daysUntilExpiration, let expiresAt = detail.item.expiresAt else { return "sin fecha de caducidad" }
        switch days {
        case 2...6: return "caduca en \(days) días"
        case 7...: return "caduca el \(shortDate(expiresAt))"
        default: return expirationLabel(for: detail).lowercased()
        }
    }

    public func frozenLabel(addedAt: Date) -> String {
        switch daysSince(addedAt) {
        case ...0: return "Congelado hoy"
        case 1: return "Congelado ayer"
        case let days: return "Congelado hace \(days) días"
        }
    }

    /// "Añadido · caduca el 15 dic" / "Añadido · sin fecha", shown after a quick add.
    public func addedConfirmation(for item: PantryItem) -> String {
        if item.location == .freezer { return "Añadido al congelador" }
        guard let expiresAt = item.expiresAt else { return "Añadido · sin fecha" }
        return "Añadido · caduca el \(shortDate(expiresAt))"
    }
}
