import Foundation

/// Una unidad de un ingrediente en la despensa (un pack de yogures, una bolsa de espinacas...).
/// El mismo ingrediente puede aparecer varias veces con fechas de caducidad distintas.
public struct PantryItem: Identifiable, Codable, Equatable, Sendable {
    public let id: String
    public let ingredientId: String
    public var location: StorageLocation
    public let addedAt: Date
    /// Opcional: el usuario puede no conocerla. No cuenta mientras la unidad está en el congelador.
    public var expiresAt: Date?

    public init(id: String, ingredientId: String, location: StorageLocation, addedAt: Date, expiresAt: Date?) {
        self.id = id
        self.ingredientId = ingredientId
        self.location = location
        self.addedAt = addedAt
        self.expiresAt = expiresAt
    }

    /// Días de calendario que faltan hasta `expiresAt`, contados desde el inicio del día de `now`.
    /// `0` significa que caduca hoy y un valor negativo, que ya ha caducado.
    /// `nil` si no hay fecha o la unidad está congelada.
    public func daysUntilExpiration(asOf now: Date, calendar: Calendar) -> Int? {
        guard location == .fridge, let expiresAt else { return nil }
        return calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: now),
            to: calendar.startOfDay(for: expiresAt)
        ).day
    }

    /// Lo que caduca hoy todavía se puede usar; a partir de mañana está caducado.
    public func isExpired(asOf now: Date, calendar: Calendar) -> Bool {
        guard let days = daysUntilExpiration(asOf: now, calendar: calendar) else { return false }
        return days < 0
    }
}
