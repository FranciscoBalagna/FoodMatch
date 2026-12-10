import Foundation
import Testing
import FoodMatchDomain
import FoodMatchPresentation
import FoodMatchTestSupport

@Suite("PantryFormatter")
struct PantryFormatterTests {
    private let formatter = PantryFormatter(now: { referenceDate }, calendar: testCalendar)

    private func detail(_ item: PantryItem, ingredient: Ingredient = Fixtures.eggs) -> PantryItemDetail {
        PantryItemDetail(
            item: item,
            ingredient: ingredient,
            daysUntilExpiration: item.daysUntilExpiration(asOf: referenceDate, calendar: testCalendar),
            status: ExpirationStatus(item: item, now: referenceDate, calendar: testCalendar)
        )
    }

    @Test("Relative expiration labels", arguments: [
        (-3, "Caducó hace 3 días"), (-1, "Caducó ayer"), (0, "Caduca hoy"), (1, "Caduca mañana"), (2, "En 2 días"), (6, "En 6 días")
    ])
    func relativeLabels(days: Int, expected: String) {
        #expect(formatter.expirationLabel(for: detail(Fixtures.item("eggs", expiresIn: days))) == expected)
    }

    @Test("From 7 days on, a short Spanish date")
    func shortDate() {
        // referenceDate is 6 Dec 2025 (UTC); in 9 days it is 15 Dec.
        #expect(formatter.expirationLabel(for: detail(Fixtures.item("eggs", expiresIn: 9))) == "15 dic")
    }

    @Test("Undated and frozen labels")
    func undatedAndFrozen() {
        #expect(formatter.expirationLabel(for: detail(Fixtures.item("eggs"))) == "Sin fecha")
        // Fixtures add items one day before the reference date.
        #expect(formatter.expirationLabel(for: detail(Fixtures.item("chicken", .freezer, expiresIn: 3), ingredient: Fixtures.chicken)) == "Congelado ayer")
        #expect(formatter.frozenLabel(addedAt: daysAgo(4)) == "Congelado hace 4 días")
        #expect(formatter.frozenLabel(addedAt: referenceDate) == "Congelado hoy")
    }

    @Test("Spoken phrase reads naturally after the name")
    func spoken() {
        #expect(formatter.spokenExpiration(for: detail(Fixtures.item("eggs", expiresIn: 2))) == "caduca en 2 días")
        #expect(formatter.spokenExpiration(for: detail(Fixtures.item("eggs", expiresIn: 9))) == "caduca el 15 dic")
        #expect(formatter.spokenExpiration(for: detail(Fixtures.item("eggs", expiresIn: 1))) == "caduca mañana")
        #expect(formatter.spokenExpiration(for: detail(Fixtures.item("eggs"))) == "sin fecha de caducidad")
    }

    @Test("Quick add confirmation")
    func confirmation() {
        #expect(formatter.addedConfirmation(for: Fixtures.item("eggs", expiresIn: 9)) == "Añadido · caduca el 15 dic")
        #expect(formatter.addedConfirmation(for: Fixtures.item("eggs")) == "Añadido · sin fecha")
        #expect(formatter.addedConfirmation(for: Fixtures.item("chicken", .freezer)) == "Añadido al congelador")
    }
}
