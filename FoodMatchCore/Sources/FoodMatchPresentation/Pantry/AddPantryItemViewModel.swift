import Foundation
import Observation
import FoodMatchDomain

/// Ingredients of one category in the add sheet.
public struct IngredientGroup: Identifiable, Equatable, Sendable {
    public var id: String { category }
    public let category: String
    public let ingredients: [Ingredient]
}

/// Draft of an ingredient that is not in the catalogue yet.
public struct NewIngredientDraft: Hashable, Sendable {
    /// Closed list shown in the category picker.
    public static let categories = ["Frutas y verduras", "Lácteos", "Carne y pescado", "Despensa", "Congelados", "Otros"]
    public static let defaultShelfLifeDays = 5

    public var name: String
    public var category: String = "Otros"
    public var expirationType: ExpirationType = .high
    public var isFreezerFriendly = false
    public var shelfLifeDays = NewIngredientDraft.defaultShelfLifeDays

    public init(name: String) {
        self.name = name
    }

    public var canSave: Bool { !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
}

/// "Add to pantry" sheet: searchable catalogue, one-tap add with an estimated date, full form and
/// creating an ingredient that is missing.
@Observable
@MainActor
public final class AddPantryItemViewModel {
    public private(set) var catalogue: LoadState<[Ingredient]> = .idle
    public var searchText = ""
    /// Confirmation shown for a few seconds on the row of an ingredient just added ("Añadido · caduca el 15 dic").
    public private(set) var confirmations: [String: String] = [:]
    public private(set) var actionError: String?

    public let formatter: PantryFormatter

    private let listIngredients: any IngredientRepository
    private let addItem: AddPantryItemUseCase
    private let createIngredientUseCase: CreateIngredientUseCase
    private let now: @Sendable () -> Date
    private let calendar: Calendar

    public init(
        ingredients: any IngredientRepository,
        addItem: AddPantryItemUseCase,
        createIngredient: CreateIngredientUseCase,
        now: @escaping @Sendable () -> Date,
        calendar: Calendar
    ) {
        self.listIngredients = ingredients
        self.addItem = addItem
        self.createIngredientUseCase = createIngredient
        self.now = now
        self.calendar = calendar
        self.formatter = PantryFormatter(now: now, calendar: calendar)
    }

    // MARK: - Derived state

    private var trimmedSearch: String { searchText.trimmingCharacters(in: .whitespacesAndNewlines) }

    /// Catalogue filtered by the search (ignoring case and accents), grouped by category, both sorted by name.
    public var groups: [IngredientGroup] {
        let all = catalogue.value ?? []
        let query = trimmedSearch
        let matches = query.isEmpty ? all : all.filter {
            $0.name.range(of: query, options: [.caseInsensitive, .diacriticInsensitive]) != nil
        }
        let byCategory = Dictionary(grouping: matches, by: \.category)
        return byCategory.keys.sorted(by: Self.localizedLess).map { category in
            IngredientGroup(
                category: category,
                ingredients: byCategory[category, default: []].sorted { Self.localizedLess($0.name, $1.name) }
            )
        }
    }

    /// Offer «Crear "…"» when there is a search and no ingredient has exactly that name.
    public var canCreateFromSearch: Bool {
        let query = trimmedSearch
        guard !query.isEmpty else { return false }
        return !(catalogue.value ?? []).contains {
            $0.name.compare(query, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
        }
    }

    public func makeDraftFromSearch() -> NewIngredientDraft {
        NewIngredientDraft(name: trimmedSearch)
    }

    /// Estimated date for the full form, or `nil` if the ingredient has no typical shelf life.
    public func estimatedExpiration(for ingredient: Ingredient) -> Date? {
        AddPantryItemUseCase.estimatedExpiration(for: ingredient, addedAt: now(), calendar: calendar)
    }

    /// "15 dic (estimada)" for the date row of the full form.
    public func estimatedExpirationLabel(for ingredient: Ingredient) -> String {
        guard let date = estimatedExpiration(for: ingredient) else { return "Sin fecha" }
        return "\(formatter.shortDate(date)) (estimada)"
    }

    public var expirationDateRange: ClosedRange<Date> {
        let today = calendar.startOfDay(for: now())
        let limit = calendar.date(byAdding: .year, value: 2, to: today) ?? today
        return today...limit
    }

    // MARK: - Intents

    public func load() async {
        if catalogue.value == nil { catalogue = .loading }
        do {
            // Archived ingredients only live on in recipes: they are not offered again (ADR 0010).
            catalogue = .loaded(try await listIngredients.fetchAll().filter { !$0.isArchived })
        } catch {
            catalogue = .failed(message: "No se ha podido cargar el catálogo.")
        }
    }

    /// Where the one-tap add puts an ingredient: frozen products go to the freezer, the rest to the fridge.
    public func quickAddLocation(for ingredient: Ingredient) -> StorageLocation {
        ingredient.category == StarterCatalog.frozenCategory && ingredient.isFreezerFriendly ? .freezer : .fridge
    }

    /// One tap, with the estimated date. The sheet stays open to keep adding.
    @discardableResult
    public func quickAdd(_ ingredient: Ingredient) async -> Bool {
        await add(ingredientId: ingredient.id, location: quickAddLocation(for: ingredient), expiration: .estimated)
    }

    /// Full form. `location` falls back to the fridge if the ingredient cannot be frozen.
    @discardableResult
    public func add(ingredient: Ingredient, location: StorageLocation, expiresAt: Date?, withoutDate: Bool) async -> Bool {
        let resolvedLocation: StorageLocation = ingredient.isFreezerFriendly ? location : .fridge
        let expiration: AddPantryItemUseCase.Expiration
        if resolvedLocation == .freezer || withoutDate {
            expiration = .none
        } else if let expiresAt {
            expiration = .date(expiresAt)
        } else {
            expiration = .estimated
        }
        return await add(ingredientId: ingredient.id, location: resolvedLocation, expiration: expiration)
    }

    /// Whether `date` is the estimated date for `ingredient`, to label it «(estimada)» in the form.
    public func isEstimatedDate(_ date: Date, for ingredient: Ingredient) -> Bool {
        guard let estimated = estimatedExpiration(for: ingredient) else { return false }
        return calendar.isDate(estimated, inSameDayAs: date)
    }

    public func dismissActionError() { actionError = nil }

    public func clearConfirmation(for ingredientId: String) {
        confirmations[ingredientId] = nil
    }

    /// Creates the ingredient (or returns the existing one with that name) and reloads the catalogue.
    public func createIngredient(_ draft: NewIngredientDraft) async -> Ingredient? {
        do {
            let ingredient = try await createIngredientUseCase.execute(
                name: draft.name,
                category: draft.category,
                expirationType: draft.expirationType,
                isFreezerFriendly: draft.isFreezerFriendly,
                defaultShelfLifeDays: draft.expirationType == .high ? draft.shelfLifeDays : nil
            )
            actionError = nil
            searchText = ""
            await load()
            return ingredient
        } catch {
            actionError = "No se ha podido crear el ingrediente."
            return nil
        }
    }

    private func add(ingredientId: String, location: StorageLocation, expiration: AddPantryItemUseCase.Expiration) async -> Bool {
        do {
            let item = try await addItem.execute(ingredientId: ingredientId, location: location, expiration: expiration)
            confirmations[ingredientId] = formatter.addedConfirmation(for: item)
            actionError = nil
            return true
        } catch {
            actionError = "No se ha podido añadir a la despensa."
            return false
        }
    }

    private static func localizedLess(_ lhs: String, _ rhs: String) -> Bool {
        lhs.compare(rhs, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedAscending
    }
}
