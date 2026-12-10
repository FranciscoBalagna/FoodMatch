import Foundation
import Testing
@testable import FoodMatchDomain
import FoodMatchTestSupport

@Suite("Pantry items and expiration")
struct PantryTests {
    @Test("Days until expiration are counted in calendar days", arguments: [(-2, -2), (0, 0), (1, 1), (6, 6)])
    func daysUntilExpiration(offset: Int, expected: Int) {
        let item = Fixtures.item("eggs", expiresIn: offset)
        #expect(item.daysUntilExpiration(asOf: referenceDate, calendar: testCalendar) == expected)
    }

    @Test("Something that expires today is still usable; from tomorrow on it is expired")
    func expiresTodayIsNotExpired() {
        #expect(!Fixtures.item("eggs", expiresIn: 0).isExpired(asOf: referenceDate, calendar: testCalendar))
        #expect(Fixtures.item("eggs", expiresIn: -1).isExpired(asOf: referenceDate, calendar: testCalendar))
    }

    @Test("Expiration flips at midnight, not 24 hours later")
    func dayChange() throws {
        let lateTonight = try #require(testCalendar.date(bySettingHour: 23, minute: 0, second: 0, of: referenceDate))
        let item = PantryItem(id: "i", ingredientId: "eggs", location: .fridge, addedAt: daysAgo(3), expiresAt: lateTonight)
        let justAfterMidnight = try #require(testCalendar.date(byAdding: .minute, value: 90, to: testCalendar.startOfDay(for: inDays(1))))

        #expect(!item.isExpired(asOf: referenceDate, calendar: testCalendar))
        #expect(item.isExpired(asOf: justAfterMidnight, calendar: testCalendar))
    }

    @Test("Frozen items never expire and have no countdown")
    func frozenItemsIgnoreTheirDate() {
        let frozen = Fixtures.item("chicken", .freezer, expiresIn: -10)
        #expect(frozen.daysUntilExpiration(asOf: referenceDate, calendar: testCalendar) == nil)
        #expect(!frozen.isExpired(asOf: referenceDate, calendar: testCalendar))
    }

    @Test("An ingredient is usable if at least one unit has not expired")
    func usableIngredients() {
        let pantry = PantryState(items: [
            Fixtures.item("eggs", expiresIn: -1),
            Fixtures.item("eggs", expiresIn: 3),
            Fixtures.item("spinach", expiresIn: -1),
            Fixtures.item("chicken", .freezer, expiresIn: -5)
        ])

        #expect(pantry.usableIngredientIds(in: [.fridge], asOf: referenceDate, calendar: testCalendar) == ["eggs"])
        #expect(pantry.usableIngredientIds(in: [.fridge, .freezer], asOf: referenceDate, calendar: testCalendar) == ["eggs", "chicken"])
    }

    @Test("Urgency uses the closest date among usable fridge units")
    func earliestExpiration() {
        let pantry = PantryState(items: [
            Fixtures.item("eggs", expiresIn: 5),
            Fixtures.item("eggs", expiresIn: 2),
            Fixtures.item("eggs", expiresIn: -1),
            Fixtures.item("eggs"),
            Fixtures.item("chicken", .freezer, expiresIn: 1)
        ])

        #expect(pantry.earliestFridgeExpirationByIngredientId(asOf: referenceDate, calendar: testCalendar) == ["eggs": inDays(2)])
    }

    // MARK: - Repository contract (in memory)

    @Test("Freezing keeps the date; thawing sets a new one")
    func freezeAndThaw() async throws {
        let item = Fixtures.item("chicken", expiresIn: 2, id: "c1")
        let repository = InMemoryPantryRepository(state: PantryState(items: [item]))

        try await repository.moveToFreezer(itemId: "c1")
        #expect(try await repository.current().items.first?.location == .freezer)
        #expect(try await repository.current().items.first?.expiresAt == inDays(2))

        try await repository.moveToFridge(itemId: "c1", expiresAt: inDays(1))
        #expect(try await repository.current().items.first == PantryItem(
            id: "c1", ingredientId: "chicken", location: .fridge, addedAt: item.addedAt, expiresAt: inDays(1)
        ))
    }

    @Test("Operating on a unit that does not exist throws")
    func unknownItemThrows() async {
        let repository = InMemoryPantryRepository()
        await #expect(throws: PantryError.itemNotFound(id: "nope")) {
            try await repository.moveToFreezer(itemId: "nope")
        }
    }
}

@Suite("AddPantryItemUseCase")
struct AddPantryItemUseCaseTests {
    private let yogurt = Ingredient(id: "yogurt", name: "Yogurt", category: "dairy",
                                    expirationType: .high, isFreezerFriendly: false, defaultShelfLifeDays: 10)

    private func makeSUT(_ pantry: InMemoryPantryRepository) -> AddPantryItemUseCase {
        AddPantryItemUseCase(
            pantryRepository: pantry,
            ingredientRepository: InMemoryIngredientRepository(ingredients: Fixtures.allIngredients + [yogurt]),
            now: { referenceDate },
            calendar: testCalendar,
            makeId: { "new-item" }
        )
    }

    @Test("Without a date, the expiration is estimated from the typical shelf life")
    func estimatesExpiration() async throws {
        let pantry = InMemoryPantryRepository()

        let item = try await makeSUT(pantry).execute(ingredientId: "yogurt")

        #expect(item == PantryItem(id: "new-item", ingredientId: "yogurt", location: .fridge,
                                   addedAt: referenceDate, expiresAt: inDays(10)))
        #expect(try await pantry.current().items == [item])
    }

    @Test("The date on the package wins over the estimate")
    func explicitDateWins() async throws {
        let item = try await makeSUT(InMemoryPantryRepository()).execute(ingredientId: "yogurt", expiresAt: inDays(3))
        #expect(item.expiresAt == inDays(3))
    }

    @Test("No estimate for frozen units or ingredients without a typical shelf life")
    func noEstimate() async throws {
        let sut = makeSUT(InMemoryPantryRepository())
        #expect(try await sut.execute(ingredientId: "yogurt", location: .freezer).expiresAt == nil)
        #expect(try await sut.execute(ingredientId: "eggs").expiresAt == nil)
    }

    @Test("An explicit 'no date' wins over the estimate")
    func explicitNoDate() async throws {
        let item = try await makeSUT(InMemoryPantryRepository()).execute(ingredientId: "yogurt", location: .fridge, expiration: .none)
        #expect(item.expiresAt == nil)
    }

    @Test("Adding an unknown ingredient throws")
    func unknownIngredient() async {
        await #expect(throws: PantryError.unknownIngredient(id: "ghost")) {
            try await makeSUT(InMemoryPantryRepository()).execute(ingredientId: "ghost")
        }
    }
}
