import Foundation

/// Añade una unidad a la despensa. Introducir la fecha nunca es obligatorio: si el usuario no la da,
/// se estima con la vida típica del ingrediente en nevera y se puede corregir después.
public struct AddPantryItemUseCase: Sendable {
    private let pantryRepository: any PantryRepository
    private let ingredientRepository: any IngredientRepository
    private let now: @Sendable () -> Date
    private let calendar: Calendar
    private let makeId: @Sendable () -> String

    public init(
        pantryRepository: any PantryRepository,
        ingredientRepository: any IngredientRepository,
        now: @escaping @Sendable () -> Date = { .now },
        calendar: Calendar = .current,
        makeId: @escaping @Sendable () -> String = { UUID().uuidString }
    ) {
        self.pantryRepository = pantryRepository
        self.ingredientRepository = ingredientRepository
        self.now = now
        self.calendar = calendar
        self.makeId = makeId
    }

    /// Caducidad estimada para una unidad en nevera, o `nil` si el ingrediente no tiene vida típica.
    public static func estimatedExpiration(for ingredient: Ingredient, addedAt: Date, calendar: Calendar) -> Date? {
        guard let days = ingredient.defaultShelfLifeDays else { return nil }
        return calendar.date(byAdding: .day, value: days, to: addedAt)
    }

    /// - Parameter expiresAt: la fecha del envase. Si es `nil` y la unidad va a la nevera, se estima.
    ///   Las unidades congeladas no reciben estimación: la vida típica es la de nevera.
    @discardableResult
    public func execute(ingredientId: String, location: StorageLocation = .fridge, expiresAt: Date? = nil) async throws -> PantryItem {
        guard let ingredient = try await ingredientRepository.fetch(byIds: [ingredientId]).first else {
            throw PantryError.unknownIngredient(id: ingredientId)
        }
        let addedAt = now()
        let resolvedExpiration = expiresAt ?? (location == .fridge
            ? Self.estimatedExpiration(for: ingredient, addedAt: addedAt, calendar: calendar)
            : nil)
        let item = PantryItem(id: makeId(), ingredientId: ingredientId, location: location,
                              addedAt: addedAt, expiresAt: resolvedExpiration)
        try await pantryRepository.add(item)
        return item
    }
}
