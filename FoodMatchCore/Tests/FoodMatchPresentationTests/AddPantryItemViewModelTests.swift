import Foundation
import Testing
import FoodMatchDomain
import FoodMatchPresentation
import FoodMatchTestSupport

@MainActor
@Suite("AddPantryItemViewModel")
struct AddPantryItemViewModelTests {
    private let yogurt = Ingredient(id: "yogurt", name: "Yogur", category: "Lácteos", expirationType: .high,
                                    isFreezerFriendly: false, defaultShelfLifeDays: 10)
    private let lemon = Ingredient(id: "lemon", name: "Limón", category: "Frutas y verduras", expirationType: .high,
                                   isFreezerFriendly: false, defaultShelfLifeDays: 14)
    private let chicken = Ingredient(id: "chicken", name: "Pollo", category: "Carne y pescado", expirationType: .high,
                                     isFreezerFriendly: true, defaultShelfLifeDays: 2)

    private func makeViewModel() -> (AddPantryItemViewModel, InMemoryPantryRepository, InMemoryIngredientRepository) {
        let pantry = InMemoryPantryRepository()
        let ingredients = InMemoryIngredientRepository(ingredients: [yogurt, lemon, chicken])
        let counter = Counter()
        let viewModel = AddPantryItemViewModel(
            ingredients: ingredients,
            addItem: AddPantryItemUseCase(pantryRepository: pantry, ingredientRepository: ingredients,
                                          now: { referenceDate }, calendar: testCalendar, makeId: { counter.next() }),
            createIngredient: CreateIngredientUseCase(ingredientRepository: ingredients, makeId: { "created" }),
            now: { referenceDate },
            calendar: testCalendar
        )
        return (viewModel, pantry, ingredients)
    }

    @Test("Archived ingredients are not offered")
    func hidesArchived() async throws {
        let (viewModel, _, ingredients) = makeViewModel()
        try await ingredients.upsert(lemon.withArchived(true))

        await viewModel.load()

        #expect(viewModel.groups.flatMap { $0.ingredients.map(\.id) }.sorted() == ["chicken", "yogurt"])
    }

    @Test("Catalogue is grouped by category and filtered ignoring case and accents")
    func groupsAndSearch() async {
        let (viewModel, _, _) = makeViewModel()
        await viewModel.load()

        #expect(viewModel.groups.map(\.category) == ["Carne y pescado", "Frutas y verduras", "Lácteos"])

        viewModel.searchText = "limon"
        #expect(viewModel.groups.map { $0.ingredients.map(\.id) } == [["lemon"]])
        #expect(!viewModel.canCreateFromSearch)

        viewModel.searchText = "nata"
        #expect(viewModel.groups.isEmpty)
        #expect(viewModel.canCreateFromSearch)
        #expect(viewModel.makeDraftFromSearch().name == "nata")
    }

    @Test("One tap adds to the fridge with the estimated date and shows a confirmation")
    func quickAdd() async throws {
        let (viewModel, pantry, _) = makeViewModel()
        await viewModel.load()

        #expect(await viewModel.quickAdd(yogurt))

        let item = try #require(try await pantry.current().items.first)
        #expect(item.location == .fridge)
        #expect(item.expiresAt == inDays(10))
        #expect(viewModel.confirmations["yogurt"] == "Añadido · caduca el 16 dic")
    }

    @Test("Frozen products go to the freezer in one tap")
    func quickAddFrozen() async throws {
        let peas = try #require(StarterCatalog.ingredients.first { $0.id == "frozen_peas" })
        let pantry = InMemoryPantryRepository()
        let ingredients = InMemoryIngredientRepository(ingredients: [peas])
        let viewModel = AddPantryItemViewModel(
            ingredients: ingredients,
            addItem: AddPantryItemUseCase(pantryRepository: pantry, ingredientRepository: ingredients,
                                          now: { referenceDate }, calendar: testCalendar),
            createIngredient: CreateIngredientUseCase(ingredientRepository: ingredients),
            now: { referenceDate },
            calendar: testCalendar
        )

        await viewModel.quickAdd(peas)

        #expect(try await pantry.current().items.first?.location == .freezer)
        #expect(viewModel.confirmations["frozen_peas"] == "Añadido al congelador")
    }

    @Test("Full form: explicit date, no date, and freezer")
    func fullForm() async throws {
        let (viewModel, pantry, _) = makeViewModel()
        await viewModel.load()

        await viewModel.add(ingredient: yogurt, location: .fridge, expiresAt: inDays(3), withoutDate: false)
        await viewModel.add(ingredient: lemon, location: .fridge, expiresAt: inDays(3), withoutDate: true)
        await viewModel.add(ingredient: chicken, location: .freezer, expiresAt: inDays(3), withoutDate: false)

        let items = try await pantry.current().items
        #expect(items.map(\.expiresAt) == [inDays(3), nil, nil])
        #expect(items.map(\.location) == [.fridge, .fridge, .freezer])
    }

    @Test("An ingredient that cannot be frozen always goes to the fridge")
    func nonFreezableGoesToFridge() async throws {
        let (viewModel, pantry, _) = makeViewModel()
        await viewModel.add(ingredient: yogurt, location: .freezer, expiresAt: nil, withoutDate: false)
        #expect(try await pantry.current().items.first?.location == .fridge)
        #expect(try await pantry.current().items.first?.expiresAt == inDays(10))
    }

    @Test("Estimated label for the form")
    func estimatedLabel() {
        let (viewModel, _, _) = makeViewModel()
        #expect(viewModel.estimatedExpirationLabel(for: yogurt) == "16 dic (estimada)")
        #expect(viewModel.estimatedExpirationLabel(for: Fixtures.rice) == "Sin fecha")
    }

    @Test("Creating an ingredient adds it to the catalogue and clears the search")
    func createIngredient() async throws {
        let (viewModel, _, ingredients) = makeViewModel()
        await viewModel.load()
        viewModel.searchText = "Nata"
        var draft = viewModel.makeDraftFromSearch()
        draft.category = "Lácteos"

        let created = try #require(await viewModel.createIngredient(draft))

        #expect(created.name == "Nata")
        #expect(created.defaultShelfLifeDays == NewIngredientDraft.defaultShelfLifeDays)
        #expect(viewModel.searchText.isEmpty)
        #expect(try await ingredients.fetchAll().contains(created))
        #expect(viewModel.groups.flatMap(\.ingredients).contains(created))
    }

    @Test("A draft with a blank name cannot be saved")
    func blankDraft() {
        #expect(!NewIngredientDraft(name: "  ").canSave)
        #expect(NewIngredientDraft(name: "Nata").canSave)
    }
}

/// Deterministic ids for added items.
private final class Counter: @unchecked Sendable {
    private var value = 0
    private let lock = NSLock()

    func next() -> String {
        lock.lock()
        defer { lock.unlock() }
        value += 1
        return "item-\(value)"
    }
}
