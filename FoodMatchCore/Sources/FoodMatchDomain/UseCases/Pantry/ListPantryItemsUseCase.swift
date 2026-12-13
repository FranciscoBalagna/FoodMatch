import Foundation

/// Contenido de la despensa separado por ubicación y ordenado para decidir qué usar primero.
public struct PantryOverview: Equatable, Sendable {
    /// Nevera: primero lo caducado y lo que caduca antes; lo que no tiene fecha, al final.
    public let fridge: [PantryItemDetail]
    /// Congelador: lo último que se añadió, primero.
    public let freezer: [PantryItemDetail]

    public init(fridge: [PantryItemDetail], freezer: [PantryItemDetail]) {
        self.fridge = fridge
        self.freezer = freezer
    }

    public var isEmpty: Bool { fridge.isEmpty && freezer.isEmpty }
}

public struct ListPantryItemsUseCase: Sendable {
    private let pantryRepository: any PantryRepository
    private let ingredientRepository: any IngredientRepository
    private let now: @Sendable () -> Date
    private let calendar: Calendar

    public init(
        pantryRepository: any PantryRepository,
        ingredientRepository: any IngredientRepository,
        now: @escaping @Sendable () -> Date = { .now },
        calendar: Calendar = .current
    ) {
        self.pantryRepository = pantryRepository
        self.ingredientRepository = ingredientRepository
        self.now = now
        self.calendar = calendar
    }

    /// Las unidades cuyo ingrediente ya no existe en el catálogo no se muestran (ver «Deuda conocida»).
    public func execute() async throws -> PantryOverview {
        let now = self.now()
        async let pantryTask = pantryRepository.current()
        async let ingredientsTask = ingredientRepository.fetchAll()
        let (pantry, ingredients) = try await (pantryTask, ingredientsTask)

        let ingredientsById = Dictionary(ingredients.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let details: [PantryItemDetail] = pantry.items.compactMap { item in
            guard let ingredient = ingredientsById[item.ingredientId] else { return nil }
            return PantryItemDetail(
                item: item,
                ingredient: ingredient,
                daysUntilExpiration: item.daysUntilExpiration(asOf: now, calendar: calendar),
                status: ExpirationStatus(item: item, now: now, calendar: calendar)
            )
        }

        return PantryOverview(
            fridge: details.filter { $0.item.location == .fridge }.sorted(by: Self.fridgeOrder),
            freezer: details.filter { $0.item.location == .freezer }.sorted(by: Self.freezerOrder)
        )
    }

    static func fridgeOrder(_ lhs: PantryItemDetail, _ rhs: PantryItemDetail) -> Bool {
        switch (lhs.item.expiresAt, rhs.item.expiresAt) {
        case let (l?, r?) where l != r: return l < r
        case (.some, .none): return true
        case (.none, .some): return false
        default: return nameOrder(lhs, rhs)
        }
    }

    static func freezerOrder(_ lhs: PantryItemDetail, _ rhs: PantryItemDetail) -> Bool {
        if lhs.item.addedAt != rhs.item.addedAt { return lhs.item.addedAt > rhs.item.addedAt }
        return nameOrder(lhs, rhs)
    }

    static func nameOrder(_ lhs: PantryItemDetail, _ rhs: PantryItemDetail) -> Bool {
        let byName = lhs.ingredient.name.compare(rhs.ingredient.name, options: [.caseInsensitive, .diacriticInsensitive])
        if byName != .orderedSame { return byName == .orderedAscending }
        return lhs.item.id < rhs.item.id
    }
}
