import Foundation
import Testing
@testable import FoodMatchDomain
import FoodMatchTestSupport

@Suite("Expiration status")
struct ExpirationStatusTests {
    @Test("Fridge items are classified by days left", arguments: [
        (-1, ExpirationStatus.expired), (0, .urgent), (1, .urgent), (2, .soon), (6, .soon), (7, .fresh), (30, .fresh)
    ])
    func fridgeStatus(days: Int, expected: ExpirationStatus) {
        let status = ExpirationStatus(item: Fixtures.item("eggs", expiresIn: days), now: referenceDate, calendar: testCalendar)
        #expect(status == expected)
    }

    @Test("No date means unknown; frozen wins over any date")
    func unknownAndFrozen() {
        #expect(ExpirationStatus(item: Fixtures.item("eggs"), now: referenceDate, calendar: testCalendar) == .unknown)
        #expect(ExpirationStatus(item: Fixtures.item("chicken", .freezer, expiresIn: -3), now: referenceDate, calendar: testCalendar) == .frozen)
    }

    @Test("Status thresholds match the urgency scorer")
    func thresholdsMatchUrgency() {
        let scorer = UrgencyScorer(weight: 1)
        #expect(scorer.fullUrgencyDays == ExpirationStatus.urgentDays)
        #expect(scorer.noUrgencyDays == ExpirationStatus.freshDays)
    }
}

@Suite("ListPantryItemsUseCase")
struct ListPantryItemsUseCaseTests {
    private func makeSUT(_ items: [PantryItem], ingredients: [Ingredient] = Fixtures.allIngredients) -> ListPantryItemsUseCase {
        ListPantryItemsUseCase(
            pantryRepository: InMemoryPantryRepository(state: PantryState(items: items)),
            ingredientRepository: InMemoryIngredientRepository(ingredients: ingredients),
            now: { referenceDate },
            calendar: testCalendar
        )
    }

    @Test("An empty pantry gives an empty overview")
    func emptyPantry() async throws {
        #expect(try await makeSUT([]).execute().isEmpty)
    }

    @Test("Fridge: expired and closest first, undated last; freezer by name when added the same day")
    func ordering() async throws {
        let overview = try await makeSUT([
            Fixtures.item("rice", id: "rice-nodate"),
            Fixtures.item("eggs", expiresIn: 5, id: "eggs-5"),
            Fixtures.item("spinach", expiresIn: -1, id: "spinach-expired"),
            Fixtures.item("pasta", expiresIn: 1, id: "pasta-1"),
            Fixtures.item("tomato-sauce", .freezer, id: "sauce-frozen"),
            Fixtures.item("chicken", .freezer, expiresIn: 2, id: "chicken-frozen")
        ]).execute()

        #expect(overview.fridge.map(\.id) == ["spinach-expired", "pasta-1", "eggs-5", "rice-nodate"])
        #expect(overview.fridge.map(\.status) == [.expired, .urgent, .soon, .unknown])
        #expect(overview.fridge.map(\.daysUntilExpiration) == [-1, 1, 5, nil])
        #expect(overview.freezer.map(\.id) == ["chicken-frozen", "sauce-frozen"])
        #expect(overview.freezer.allSatisfy { $0.status == .frozen && $0.daysUntilExpiration == nil })
    }

    @Test("Freezer shows the most recently added first")
    func freezerByAddedAt() async throws {
        let old = PantryItem(id: "old", ingredientId: "chicken", location: .freezer, addedAt: daysAgo(10), expiresAt: nil)
        let recent = PantryItem(id: "recent", ingredientId: "tomato-sauce", location: .freezer, addedAt: daysAgo(2), expiresAt: nil)

        let overview = try await makeSUT([old, recent]).execute()

        #expect(overview.freezer.map(\.id) == ["recent", "old"])
    }

    @Test("Ties on the same date are ordered by ingredient name")
    func sameDateByName() async throws {
        let overview = try await makeSUT([
            Fixtures.item("spinach", expiresIn: 2, id: "s"),
            Fixtures.item("eggs", expiresIn: 2, id: "e")
        ]).execute()

        #expect(overview.fridge.map(\.ingredient.name) == ["Eggs", "Spinach"])
    }

    @Test("Units whose ingredient is no longer in the catalogue are left out")
    func orphansAreHidden() async throws {
        let overview = try await makeSUT([Fixtures.item("ghost", expiresIn: 1), Fixtures.item("eggs", expiresIn: 1)]).execute()
        #expect(overview.fridge.map(\.item.ingredientId) == ["eggs"])
    }
}

@Suite("Pantry management use cases")
struct ManagePantryItemUseCasesTests {
    @Test("Removing a unit takes it out of the pantry")
    func remove() async throws {
        let repository = InMemoryPantryRepository(state: PantryState(items: [Fixtures.item("eggs", id: "e1"), Fixtures.item("rice", id: "r1")]))

        try await RemovePantryItemUseCase(pantryRepository: repository).execute(itemId: "e1")

        #expect(try await repository.current().items.map(\.id) == ["r1"])
    }

    @Test("Correcting the date keeps everything else")
    func updateExpiration() async throws {
        let original = Fixtures.item("eggs", expiresIn: 10, id: "e1")
        let repository = InMemoryPantryRepository(state: PantryState(items: [original]))

        let updated = try await UpdatePantryItemExpirationUseCase(pantryRepository: repository).execute(itemId: "e1", expiresAt: inDays(3))

        #expect(updated == PantryItem(id: "e1", ingredientId: "eggs", location: .fridge, addedAt: original.addedAt, expiresAt: inDays(3)))
        #expect(try await repository.current().items == [updated])
    }

    @Test("The date can be cleared")
    func clearExpiration() async throws {
        let repository = InMemoryPantryRepository(state: PantryState(items: [Fixtures.item("eggs", expiresIn: 10, id: "e1")]))
        let updated = try await UpdatePantryItemExpirationUseCase(pantryRepository: repository).execute(itemId: "e1", expiresAt: nil)
        #expect(updated.expiresAt == nil)
    }

    @Test("Correcting a unit that does not exist throws")
    func updateUnknown() async {
        await #expect(throws: PantryError.itemNotFound(id: "nope")) {
            try await UpdatePantryItemExpirationUseCase(pantryRepository: InMemoryPantryRepository()).execute(itemId: "nope", expiresAt: nil)
        }
    }

    @Test("Freeze then thaw with a new date")
    func freezeAndThaw() async throws {
        let repository = InMemoryPantryRepository(state: PantryState(items: [Fixtures.item("chicken", expiresIn: 2, id: "c1")]))
        let sut = MovePantryItemUseCase(pantryRepository: repository)

        try await sut.freeze(itemId: "c1")
        #expect(try await repository.current().items.first?.location == .freezer)

        try await sut.thaw(itemId: "c1", expiresAt: inDays(1))
        let item = try #require(try await repository.current().items.first)
        #expect(item.location == .fridge)
        #expect(item.expiresAt == inDays(1))
    }
}
