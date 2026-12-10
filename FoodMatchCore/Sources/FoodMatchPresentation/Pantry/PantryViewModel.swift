import Foundation
import Observation
import FoodMatchDomain

/// "Pantry" tab: what is in the fridge and the freezer, and the actions on each unit.
@Observable
@MainActor
public final class PantryViewModel {
    public private(set) var state: LoadState<PantryOverview> = .idle
    /// Segment shown in the list. Defaults to the fridge.
    public var location: StorageLocation = .fridge
    public var sheet: PantrySheet?
    public var path: [PantryRoute] = []
    /// Error from the last action. The list keeps showing the previous content.
    public private(set) var actionError: String?

    public let formatter: PantryFormatter

    private var loadGeneration = 0
    private let listItems: ListPantryItemsUseCase
    private let removeItem: RemovePantryItemUseCase
    private let updateExpirationUseCase: UpdatePantryItemExpirationUseCase
    private let moveItem: MovePantryItemUseCase
    private let now: @Sendable () -> Date
    private let calendar: Calendar

    public init(
        listItems: ListPantryItemsUseCase,
        removeItem: RemovePantryItemUseCase,
        updateExpiration: UpdatePantryItemExpirationUseCase,
        moveItem: MovePantryItemUseCase,
        now: @escaping @Sendable () -> Date,
        calendar: Calendar
    ) {
        self.listItems = listItems
        self.removeItem = removeItem
        self.updateExpirationUseCase = updateExpiration
        self.moveItem = moveItem
        self.now = now
        self.calendar = calendar
        self.formatter = PantryFormatter(now: now, calendar: calendar)
    }

    // MARK: - Derived state

    private var overview: PantryOverview { state.value ?? PantryOverview(fridge: [], freezer: []) }

    public var fridgeCount: Int { overview.fridge.count }
    public var freezerCount: Int { overview.freezer.count }

    /// Nothing at all in the pantry: first-time empty state.
    public var isPantryEmpty: Bool { state.value?.isEmpty ?? false }

    /// Non-empty sections of the fridge, most urgent first. Inside each section the use case's order is kept.
    public var fridgeSections: [PantrySectionRows] {
        let rows = overview.fridge.map { PantryRow(detail: $0, formatter: formatter) }
        return PantrySection.allCases.compactMap { section in
            let sectionRows = rows.filter { $0.section == section }
            return sectionRows.isEmpty ? nil : PantrySectionRows(section: section, rows: sectionRows)
        }
    }

    public var freezerRows: [PantryRow] {
        overview.freezer.map { PantryRow(detail: $0, formatter: formatter) }
    }

    /// Everything in the fridge has expired: the list warns that none of it counts for recipes.
    public var isEverythingInFridgeExpired: Bool {
        !overview.fridge.isEmpty && overview.fridge.allSatisfy { $0.status == .expired }
    }

    public func detail(for itemId: String) -> PantryItemDetail? {
        (overview.fridge + overview.freezer).first { $0.id == itemId }
    }

    /// Proposed date when thawing: today plus the ingredient's typical shelf life (never the package date).
    public func suggestedThawExpiration(for itemId: String) -> Date? {
        guard let detail = detail(for: itemId) else { return nil }
        return AddPantryItemUseCase.estimatedExpiration(for: detail.ingredient, addedAt: now(), calendar: calendar)
    }

    /// Allowed range for date pickers: from today to two years ahead. Past dates are not allowed.
    public var expirationDateRange: ClosedRange<Date> {
        let today = calendar.startOfDay(for: now())
        let limit = calendar.date(byAdding: .year, value: 2, to: today) ?? today
        return today...limit
    }

    // MARK: - Intents

    public func load() async {
        loadGeneration += 1
        let generation = loadGeneration
        if state.value == nil { state = .loading }
        do {
            let overview = try await listItems.execute()
            guard generation == loadGeneration else { return }
            state = .loaded(overview)
        } catch {
            guard generation == loadGeneration else { return }
            state = .failed(message: "No se ha podido cargar la despensa.")
        }
    }

    public func showAdd() { sheet = .add }
    public func showDetail(itemId: String) { sheet = .detail(itemId: itemId) }
    public func showThaw(itemId: String) { sheet = .thaw(itemId: itemId) }
    public func dismissActionError() { actionError = nil }

    public func remove(itemId: String) async {
        await perform(errorMessage: "No se ha podido quitar el producto.") {
            try await removeItem.execute(itemId: itemId)
        }
    }

    public func freeze(itemId: String) async {
        await perform(errorMessage: "No se ha podido congelar el producto.") {
            try await moveItem.freeze(itemId: itemId)
        }
    }

    /// Thawed food no longer follows the package date: the user gives a new one, or none.
    public func thaw(itemId: String, expiresAt: Date?) async {
        await perform(errorMessage: "No se ha podido descongelar el producto.") {
            try await moveItem.thaw(itemId: itemId, expiresAt: expiresAt)
        }
    }

    /// Fixing a date keeps the detail sheet open so the user sees the change.
    public func updateExpiration(itemId: String, expiresAt: Date?) async {
        await perform(errorMessage: "No se ha podido cambiar la fecha.", closesSheet: false) {
            try await updateExpirationUseCase.execute(itemId: itemId, expiresAt: expiresAt)
        }
    }

    /// Runs an action and reloads, because without `@Query` nothing refreshes on its own (ADR 0008).
    private func perform(errorMessage: String, closesSheet: Bool = true, _ action: () async throws -> Void) async {
        do {
            try await action()
            actionError = nil
            if closesSheet { sheet = nil }
        } catch {
            actionError = errorMessage
        }
        await load()
    }
}
