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
