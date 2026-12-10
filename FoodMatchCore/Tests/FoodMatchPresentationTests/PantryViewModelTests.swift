import Foundation
import Testing
import FoodMatchDomain
import FoodMatchPresentation
import FoodMatchTestSupport

@MainActor
@Suite("PantryViewModel")
struct PantryViewModelTests {
    private func makeViewModel(_ items: [PantryItem]) -> (PantryViewModel, InMemoryPantryRepository) {
        let pantry = InMemoryPantryRepository(state: PantryState(items: items))
        let ingredients = InMemoryIngredientRepository(ingredients: Fixtures.allIngredients)
        let viewModel = PantryViewModel(
            listItems: ListPantryItemsUseCase(pantryRepository: pantry, ingredientRepository: ingredients,
                                              now: { referenceDate }, calendar: testCalendar),
            removeItem: RemovePantryItemUseCase(pantryRepository: pantry),
            updateExpiration: UpdatePantryItemExpirationUseCase(pantryRepository: pantry),
            moveItem: MovePantryItemUseCase(pantryRepository: pantry),
            now: { referenceDate },
            calendar: testCalendar
        )
        return (viewModel, pantry)
    }

    @Test("An empty pantry is the first-time empty state, not an error")
    func emptyPantry() async {
        let (viewModel, _) = makeViewModel([])
        #expect(!viewModel.isPantryEmpty) // still idle
        await viewModel.load()
        #expect(viewModel.isPantryEmpty)
        #expect(viewModel.fridgeSections.isEmpty)
    }

    @Test("Fridge rows are grouped in urgency sections; empty sections are hidden")
    func sections() async {
        let (viewModel, _) = makeViewModel([
            Fixtures.item("eggs", expiresIn: 1, id: "eggs"),
            Fixtures.item("spinach", expiresIn: -2, id: "spinach"),
            Fixtures.item("rice", id: "rice"),
            Fixtures.item("chicken", .freezer, id: "chicken")
        ])

        await viewModel.load()

        #expect(viewModel.fridgeSections.map(\.section) == [.expired, .useNow, .noDate])
        #expect(viewModel.fridgeSections.map { $0.rows.map(\.id) } == [["spinach"], ["eggs"], ["rice"]])
        #expect(viewModel.fridgeCount == 3)
        #expect(viewModel.freezerCount == 1)
        #expect(viewModel.freezerRows.map(\.expirationLabel) == ["Congelado ayer"])
        #expect(!viewModel.isEverythingInFridgeExpired)
    }

    @Test("Rows carry the accessibility phrase and only freezable fridge items can be frozen")
    func rows() async throws {
        let (viewModel, _) = makeViewModel([
            Fixtures.item("chicken", expiresIn: 2, id: "chicken"),
            Fixtures.item("eggs", expiresIn: 2, id: "eggs")
        ])
        await viewModel.load()

        let rows = try #require(viewModel.fridgeSections.first?.rows)
        #expect(rows.map(\.accessibilityLabel) == ["Chicken, meat, caduca en 2 días", "Eggs, dairy, caduca en 2 días"])
        #expect(rows.map(\.canFreeze) == [true, false])
    }

    @Test("Warns when everything in the fridge has expired")
    func everythingExpired() async {
        let (viewModel, _) = makeViewModel([Fixtures.item("eggs", expiresIn: -1), Fixtures.item("spinach", expiresIn: -3)])
        await viewModel.load()
        #expect(viewModel.isEverythingInFridgeExpired)
    }

    @Test("Removing reloads the list and closes the sheet")
    func remove() async throws {
        let (viewModel, pantry) = makeViewModel([Fixtures.item("eggs", expiresIn: 1, id: "e1")])
        await viewModel.load()
        viewModel.showDetail(itemId: "e1")

        await viewModel.remove(itemId: "e1")

        #expect(try await pantry.current().items.isEmpty)
        #expect(viewModel.fridgeCount == 0)
        #expect(viewModel.sheet == nil)
        #expect(viewModel.actionError == nil)
    }

    @Test("Freezing moves the row to the freezer")
    func freeze() async {
        let (viewModel, _) = makeViewModel([Fixtures.item("chicken", expiresIn: 2, id: "c1")])
        await viewModel.load()

        await viewModel.freeze(itemId: "c1")

        #expect(viewModel.fridgeCount == 0)
        #expect(viewModel.freezerRows.map(\.id) == ["c1"])
    }

    @Test("Thawing proposes today plus the typical shelf life and uses the chosen date")
    func thaw() async throws {
        let frozenCream = Ingredient(id: "cream", name: "Cream", category: "dairy", expirationType: .high,
                                     isFreezerFriendly: true, defaultShelfLifeDays: 3)
        let pantry = InMemoryPantryRepository(state: PantryState(items: [Fixtures.item("cream", .freezer, expiresIn: -20, id: "c1")]))
        let ingredients = InMemoryIngredientRepository(ingredients: [frozenCream])
        let viewModel = PantryViewModel(
            listItems: ListPantryItemsUseCase(pantryRepository: pantry, ingredientRepository: ingredients,
                                              now: { referenceDate }, calendar: testCalendar),
            removeItem: RemovePantryItemUseCase(pantryRepository: pantry),
            updateExpiration: UpdatePantryItemExpirationUseCase(pantryRepository: pantry),
            moveItem: MovePantryItemUseCase(pantryRepository: pantry),
            now: { referenceDate },
            calendar: testCalendar
        )
        await viewModel.load()
        viewModel.showThaw(itemId: "c1")

        #expect(viewModel.suggestedThawExpiration(for: "c1") == inDays(3))
        await viewModel.thaw(itemId: "c1", expiresAt: inDays(2))

        #expect(try await pantry.current().items.first?.expiresAt == inDays(2))
        #expect(viewModel.fridgeSections.first?.section == .thisWeek)
        #expect(viewModel.sheet == nil)
    }

    @Test("Fixing a date keeps the detail sheet open and refreshes the row")
    func updateExpiration() async {
        let (viewModel, _) = makeViewModel([Fixtures.item("eggs", expiresIn: 10, id: "e1")])
        await viewModel.load()
        viewModel.showDetail(itemId: "e1")

        await viewModel.updateExpiration(itemId: "e1", expiresAt: inDays(1))

        #expect(viewModel.sheet == .detail(itemId: "e1"))
        #expect(viewModel.detail(for: "e1")?.status == .urgent)
    }

    @Test("A failed action shows an error and keeps the list")
    func failedAction() async {
        let (viewModel, _) = makeViewModel([Fixtures.item("eggs", expiresIn: 1, id: "e1")])
        await viewModel.load()

        await viewModel.updateExpiration(itemId: "missing", expiresAt: nil)

        #expect(viewModel.actionError == "No se ha podido cambiar la fecha.")
        #expect(viewModel.fridgeCount == 1)
    }

    @Test("Date pickers go from today to two years ahead")
    func dateRange() {
        let (viewModel, _) = makeViewModel([])
        #expect(viewModel.expirationDateRange.lowerBound == testCalendar.startOfDay(for: referenceDate))
        #expect(viewModel.expirationDateRange.upperBound == testCalendar.date(byAdding: .year, value: 2, to: testCalendar.startOfDay(for: referenceDate)))
    }
}
