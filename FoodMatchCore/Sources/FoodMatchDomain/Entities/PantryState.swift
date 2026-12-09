import Foundation

/// Foto de todo lo que hay en la nevera y en el congelador.
public struct PantryState: Codable, Equatable, Sendable {
    public var items: [PantryItem]

    public init(items: [PantryItem] = []) {
        self.items = items
    }

    public static let empty = PantryState()

    public func items(in location: StorageLocation) -> [PantryItem] {
        items.filter { $0.location == location }
    }

    /// Ingredientes con al menos una unidad sin caducar en alguna de las `locations`.
    public func usableIngredientIds(in locations: Set<StorageLocation>, asOf now: Date, calendar: Calendar) -> Set<String> {
        Set(
            items
                .filter { locations.contains($0.location) && !$0.isExpired(asOf: now, calendar: calendar) }
                .map(\.ingredientId)
        )
    }

    /// Fecha de caducidad más cercana por ingrediente, entre las unidades de nevera utilizables que tienen fecha.
    public func earliestFridgeExpirationByIngredientId(asOf now: Date, calendar: Calendar) -> [String: Date] {
        items
            .filter { $0.location == .fridge && !$0.isExpired(asOf: now, calendar: calendar) }
            .reduce(into: [:]) { partial, item in
                guard let expiresAt = item.expiresAt else { return }
                if let current = partial[item.ingredientId], current <= expiresAt { return }
                partial[item.ingredientId] = expiresAt
            }
    }
}
