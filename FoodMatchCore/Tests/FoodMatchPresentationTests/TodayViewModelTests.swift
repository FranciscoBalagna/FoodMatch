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
        filters: UserFilters = Fixtures.filters()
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
            recordMealSelection: RecordMealSelectionUseCase(mealHistoryRepository: history),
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
