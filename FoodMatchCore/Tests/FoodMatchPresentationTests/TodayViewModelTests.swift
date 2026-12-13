import Foundation
import Testing
import FoodMatchDomain
import FoodMatchPresentation
import FoodMatchTestSupport

@MainActor
@Suite("TodayViewModel")
struct TodayViewModelTests {
    private let history = InMemoryMealHistoryRepository()

    private func makeViewModel(
        recipes: [Recipe],
        pantry: PantryState,
        filters: UserFilters = Fixtures.filters(),
        recordMealSelection: RecordMealSelectionUseCase? = nil
    ) -> TodayViewModel {
        let rankRecipes = RankRecipesUseCase(
            recipeRepository: InMemoryRecipeRepository(recipes: recipes),
            ingredientRepository: InMemoryIngredientRepository(ingredients: Fixtures.allIngredients),
            pantryRepository: InMemoryPantryRepository(state: pantry),
            mealHistoryRepository: history,
            now: { referenceDate },
            calendar: testCalendar
        )
        return TodayViewModel(
            rankRecipes: rankRecipes,
            recordMealSelection: recordMealSelection ?? RecordMealSelectionUseCase(mealHistoryRepository: history),
            filters: filters,
            now: { referenceDate }
        )
    }

    @Test("starts idle and loads the ranked recipes")
    func loadsRanking() async {
        let viewModel = makeViewModel(
            recipes: [Fixtures.recipe("salad", ["spinach"]), Fixtures.recipe("pasta", ["pasta", "tomato-sauce"])],
            pantry: Fixtures.pantry(active: ["spinach", "pasta", "tomato-sauce"])
        )
        #expect(viewModel.state.value == nil)
        #expect(!viewModel.state.isLoading)

        await viewModel.load()

        #expect(viewModel.visibleRecipes.map(\.id) == ["salad", "pasta"])
    }

    @Test("groups recipes into ready, missing some (1 to 3) and incomplete (4 or more), skipping empty groups")
    func sections() async throws {
        let viewModel = makeViewModel(
            recipes: [
                Fixtures.recipe("salad", ["spinach"]),
                Fixtures.recipe("chicken-rice", ["chicken", "rice"]),
                Fixtures.recipe("three-missing", ["rice", "pasta", "tomato-sauce", "eggs"]),
                Fixtures.recipe("four-missing", ["pasta", "tomato-sauce", "eggs", "truffle"])
            ],
            pantry: Fixtures.pantry(active: ["spinach", "rice"], frozen: ["chicken"])
        )

        await viewModel.load()

        let sections = try #require(viewModel.sections)
        #expect(sections.map(\.section) == [.ready, .missingSome, .incomplete])
        // Having to thaw something still counts as ready: nothing has to be bought.
        #expect(Set(sections[0].recipes.map(\.id)) == ["salad", "chicken-rice"])
        #expect(sections[1].recipes.map(\.id) == ["three-missing"])
        #expect(sections[2].recipes.map(\.id) == ["four-missing"])
        #expect(sections.map(\.section.title) == ["Listas para hacer", "Faltan algunos ingredientes", "Incompletas"])
    }

    @Test("only groups that have recipes are shown, and craving mode has no groups")
    func sectionsSkipEmptyAndCraving() async throws {
        let recipes = [Fixtures.recipe("salad", ["spinach"])]
        let normal = makeViewModel(recipes: recipes, pantry: Fixtures.pantry(active: ["spinach"]))
        await normal.load()
        #expect(try #require(normal.sections).map(\.section) == [.ready])

        let craving = makeViewModel(recipes: recipes, pantry: .empty, filters: Fixtures.filters(craving: true))
        await craving.load()
        #expect(craving.sections == nil)
        #expect(craving.visibleRecipes.map(\.id) == ["salad"])
    }

    @Test("each availability tier falls in its group", arguments: [
        (0, TodaySection.ready), (1, .ready), (2, .missingSome), (3, .missingSome), (4, .missingSome), (5, .incomplete)
    ])
    func sectionForTier(tier: Int, section: TodaySection) {
        #expect(TodaySection(tier: tier) == section)
    }

    @Test("an empty pantry still lists every recipe, not an error")
    func emptyPantry() async {
        let viewModel = makeViewModel(recipes: [Fixtures.recipe("salad", ["spinach"])], pantry: .empty)

        await viewModel.load()

        #expect(viewModel.visibleRecipes.map(\.recipe.id) == ["salad"])
        #expect(viewModel.visibleRecipes.first?.isFullyAvailable == false)
        #expect(viewModel.showsEmptyPantryHint)
    }

    @Test("the empty-pantry hint goes away once a recipe uses something at home")
    func emptyPantryHintOnlyWithNothingAtHome() async {
        let viewModel = makeViewModel(
            recipes: [Fixtures.recipe("salad", ["spinach", "eggs"]), Fixtures.recipe("pasta", ["pasta"])],
            pantry: Fixtures.pantry(active: ["spinach"])
        )

        await viewModel.load()

        #expect(viewModel.showsEmptyPantryHint == false)
    }

    @Test("discarding hides the recipe until the filters change")
    func discard() async throws {
        let viewModel = makeViewModel(
            recipes: [Fixtures.recipe("salad", ["spinach"]), Fixtures.recipe("pasta", ["pasta"])],
            pantry: Fixtures.pantry(active: ["spinach", "pasta"])
        )
        await viewModel.load()
        let salad = try #require(viewModel.visibleRecipes.first { $0.id == "salad" })

        viewModel.discard(salad)
        #expect(viewModel.visibleRecipes.map(\.id) == ["pasta"])

        await viewModel.load()
        #expect(viewModel.visibleRecipes.map(\.id) == ["pasta"])

        await viewModel.updateFilters(Fixtures.filters(timing: .tomorrow))
        #expect(viewModel.visibleRecipes.map(\.id).contains("salad"))
    }

    @Test("the deck shows one card at a time, in ranking order, with its position")
    func deck() async throws {
        let viewModel = makeViewModel(
            recipes: [Fixtures.recipe("salad", ["spinach"]), Fixtures.recipe("pasta", ["pasta", "eggs"]), Fixtures.recipe("rice", ["rice"])],
            pantry: Fixtures.pantry(active: ["spinach", "rice"])
        )
        await viewModel.load()

        #expect(viewModel.displayMode == .cards)
        let first = try #require(viewModel.currentCard)
        #expect(first.section == .ready)
        #expect(viewModel.deckPosition == "1 de 3")
        #expect(viewModel.upcomingCards().count == 2)

        viewModel.discard(recipeId: first.id)
        #expect(viewModel.deckPosition == "2 de 3")
        #expect(viewModel.currentCard?.id != first.id)
        #expect(viewModel.upcomingCards().map(\.id) == ["pasta"])
    }

    @Test("undo brings back the last discarded card; restarting brings back all of them")
    func undoAndRestart() async throws {
        let viewModel = makeViewModel(
            recipes: [Fixtures.recipe("salad", ["spinach"]), Fixtures.recipe("rice", ["rice"])],
            pantry: Fixtures.pantry(active: ["spinach", "rice"])
        )
        await viewModel.load()
        let order = viewModel.visibleRecipes.map(\.id)
        #expect(!viewModel.canUndo)

        viewModel.discard(recipeId: order[0])
        viewModel.discard(recipeId: order[1])
        #expect(viewModel.currentCard == nil)
        #expect(viewModel.isDeckFinished)
        #expect(viewModel.deckPosition == nil)
        // The list still shows everything: discards only thin the deck.
        #expect(viewModel.sections?.flatMap { $0.recipes.map(\.id) }.count == 2)

        viewModel.undoDiscard()
        #expect(viewModel.currentCard?.id == order[1])
        #expect(!viewModel.isDeckFinished)

        viewModel.restartDeck()
        #expect(viewModel.visibleRecipes.map(\.id) == order)
        #expect(!viewModel.canUndo)
    }

    @Test("«Hoy no» is not recorded in the history")
    func discardIsNotHistory() async throws {
        let viewModel = makeViewModel(recipes: [Fixtures.recipe("salad", ["spinach"])], pantry: Fixtures.pantry(active: ["spinach"]))
        await viewModel.load()
        viewModel.discard(recipeId: "salad")
        #expect(await history.entries.isEmpty)
    }

    @Test("choosing the top card by id records it and opens it; its card is still available for the recipe screen")
    func chooseById() async throws {
        let viewModel = makeViewModel(recipes: [Fixtures.recipe("salad", ["spinach"])], pantry: Fixtures.pantry(active: ["spinach"]))
        await viewModel.load()

        await viewModel.choose(recipeId: "salad")

        #expect(viewModel.path == [.recipeDetail(recipeId: "salad")])
        #expect(viewModel.card(recipeId: "salad")?.name == "salad")
        #expect(await history.entries.map(\.recipeId) == ["salad"])
    }

    @Test("«¡Esta!» on the top card opens it and, when saved, the next card is on top on the way back")
    func acceptAdvancesDeck() async throws {
        let viewModel = makeViewModel(
            recipes: [Fixtures.recipe("salad", ["spinach"]), Fixtures.recipe("pasta", ["pasta"])],
            pantry: Fixtures.pantry(active: ["spinach", "pasta"])
        )
        await viewModel.load()
        #expect(viewModel.currentCard?.id == "salad")

        await viewModel.accept(recipeId: "salad")

        #expect(viewModel.path == [.recipeDetail(recipeId: "salad")])
        #expect(await history.entries.map(\.recipeId) == ["salad"])
        viewModel.path.removeAll()
        #expect(viewModel.currentCard?.id == "pasta")
        #expect(viewModel.card(recipeId: "salad")?.name == "salad")
        #expect(viewModel.allRecipes.map(\.id) == ["salad", "pasta"])
    }

    @Test("if saving the choice fails, the card stays on top, nothing opens and the error shows")
    func acceptFailureKeepsCard() async throws {
        let viewModel = makeViewModel(
            recipes: [Fixtures.recipe("salad", ["spinach"]), Fixtures.recipe("pasta", ["pasta"])],
            pantry: Fixtures.pantry(active: ["spinach", "pasta"]),
            recordMealSelection: RecordMealSelectionUseCase(mealHistoryRepository: FailingRecordHistoryRepository())
        )
        await viewModel.load()

        await viewModel.accept(recipeId: "salad")

        #expect(viewModel.currentCard?.id == "salad")
        #expect(viewModel.path.isEmpty)
        #expect(viewModel.actionError != nil)
    }

    @Test("a second «¡Esta!» while the first is still saving is ignored: one history entry, one recipe opened")
    func doubleAcceptSavesOnce() async throws {
        let gate = GatedHistoryRepository()
        let viewModel = makeViewModel(
            recipes: [Fixtures.recipe("salad", ["spinach"]), Fixtures.recipe("pasta", ["pasta"])],
            pantry: Fixtures.pantry(active: ["spinach", "pasta"]),
            recordMealSelection: RecordMealSelectionUseCase(mealHistoryRepository: gate)
        )
        await viewModel.load()

        let first = Task { await viewModel.accept(recipeId: "salad") }
        await gate.waitUntilCalled()
        #expect(viewModel.isSavingChoice)
        #expect(await viewModel.accept(recipeId: "salad") == false)
        #expect(await viewModel.accept(recipeId: "pasta") == false)
        await viewModel.choose(recipeId: "pasta") // from the list: also ignored meanwhile

        await gate.release()
        #expect(await first.value)
        #expect(await gate.recorded == ["salad"])
        #expect(viewModel.path == [.recipeDetail(recipeId: "salad")])
        #expect(!viewModel.isSavingChoice)
        #expect(viewModel.currentCard?.id == "pasta")
        // Already chosen: accepting it again does nothing.
        #expect(await viewModel.accept(recipeId: "salad") == false)
        #expect(await gate.recorded == ["salad"])
    }

    @Test("after a failed save the user can try again")
    func acceptRetryAfterFailure() async throws {
        let viewModel = makeViewModel(
            recipes: [Fixtures.recipe("salad", ["spinach"])],
            pantry: Fixtures.pantry(active: ["spinach"]),
            recordMealSelection: RecordMealSelectionUseCase(mealHistoryRepository: FailingRecordHistoryRepository())
        )
        await viewModel.load()

        #expect(await viewModel.accept(recipeId: "salad") == false)
        #expect(!viewModel.isSavingChoice)
        #expect(await viewModel.accept(recipeId: "salad") == false)
        #expect(viewModel.currentCard?.id == "salad")
        #expect(viewModel.actionError != nil)
    }

    @Test("choosing from the list opens the recipe and leaves the deck as it is")
    func chooseFromListKeepsDeck() async throws {
        let viewModel = makeViewModel(
            recipes: [Fixtures.recipe("salad", ["spinach"]), Fixtures.recipe("pasta", ["pasta"])],
            pantry: Fixtures.pantry(active: ["spinach", "pasta"])
        )
        await viewModel.load()

        await viewModel.choose(recipeId: "salad")

        #expect(viewModel.path == [.recipeDetail(recipeId: "salad")])
        #expect(viewModel.currentCard?.id == "salad")
    }

    @Test("«Deshacer» does not bring back a chosen card; starting again or changing filters does")
    func chosenCardAndUndo() async throws {
        let viewModel = makeViewModel(
            recipes: [Fixtures.recipe("salad", ["spinach"]), Fixtures.recipe("pasta", ["pasta"])],
            pantry: Fixtures.pantry(active: ["spinach", "pasta"])
        )
        await viewModel.load()
        await viewModel.accept(recipeId: "salad")

        #expect(!viewModel.canUndo)
        viewModel.undoDiscard()
        #expect(viewModel.currentCard?.id == "pasta")

        viewModel.restartDeck()
        #expect(viewModel.currentCard?.id == "salad")

        await viewModel.accept(recipeId: "salad")
        await viewModel.updateFilters(Fixtures.filters(craving: true))
        #expect(viewModel.visibleRecipes.map(\.id).contains("salad"))
    }

    @Test("with no recipes at all the deck is empty but not «finished»")
    func noRecipes() async {
        let viewModel = makeViewModel(recipes: [], pantry: .empty)
        await viewModel.load()
        #expect(viewModel.currentCard == nil)
        #expect(!viewModel.isDeckFinished)
    }

    @Test("choosing records the meal and opens the recipe")
    func choose() async throws {
        let viewModel = makeViewModel(
            recipes: [Fixtures.recipe("salad", ["spinach"])],
            pantry: Fixtures.pantry(active: ["spinach"])
        )
        await viewModel.load()
        let salad = try #require(viewModel.visibleRecipes.first)

        await viewModel.choose(salad)

        #expect(viewModel.path == [.recipeDetail(recipeId: "salad")])
        #expect(viewModel.actionError == nil)
        let entries = await history.entries
        #expect(entries.map(\.recipeId) == ["salad"])
        #expect(entries.first?.selectedAt == referenceDate)
    }

    @Test("a failing ranking ends in the failed state")
    func failure() async {
        let viewModel = TodayViewModel(
            rankRecipes: RankRecipesUseCase(
                recipeRepository: FailingRecipeRepository(),
                ingredientRepository: InMemoryIngredientRepository(ingredients: []),
                pantryRepository: InMemoryPantryRepository(),
                mealHistoryRepository: history,
                now: { referenceDate },
                calendar: testCalendar
            ),
            recordMealSelection: RecordMealSelectionUseCase(mealHistoryRepository: history),
            now: { referenceDate }
        )

        await viewModel.load()

        guard case .failed = viewModel.state else {
            Issue.record("Expected .failed, got \(viewModel.state)")
            return
        }
    }
}

private struct FailingRecipeRepository: RecipeRepository {
    struct Failure: Error {}
    func fetchAll() async throws -> [Recipe] { throw Failure() }
    func fetch(id: String) async throws -> Recipe? { throw Failure() }
    func upsert(_ recipe: Recipe) async throws { throw Failure() }
}

/// Ranking reads work, but recording a choice fails.
private struct FailingRecordHistoryRepository: MealHistoryRepository {
    struct Failure: Error {}
    func record(recipeId: String, at date: Date) async throws { throw Failure() }
    func lastSelection(forRecipeId recipeId: String) async throws -> Date? { nil }
    func entries(since date: Date) async throws -> [MealHistoryEntry] { [] }
}

/// Holds `record` until the test releases it, to look at the ViewModel while a choice is being saved.
private actor GatedHistoryRepository: MealHistoryRepository {
    private(set) var recorded: [String] = []
    private var gate: CheckedContinuation<Void, Never>?
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func record(recipeId: String, at date: Date) async throws {
        recorded.append(recipeId)
        waiters.forEach { $0.resume() }
        waiters = []
        await withCheckedContinuation { gate = $0 }
    }

    func lastSelection(forRecipeId recipeId: String) async throws -> Date? { nil }
    func entries(since date: Date) async throws -> [MealHistoryEntry] { [] }

    func waitUntilCalled() async {
        guard recorded.isEmpty else { return }
        await withCheckedContinuation { waiters.append($0) }
    }

    func release() {
        gate?.resume()
        gate = nil
    }
}
