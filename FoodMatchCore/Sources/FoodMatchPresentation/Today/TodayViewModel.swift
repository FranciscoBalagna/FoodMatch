import Foundation
import Observation
import FoodMatchDomain

/// "Today" tab: ranked recipes the user swipes through.
@Observable
@MainActor
public final class TodayViewModel {
    public private(set) var state: LoadState<[RecipeRankingResult]> = .idle
    public private(set) var filters: UserFilters
    /// Error from the last user action (choose a recipe). Loading errors go to `state`.
    public private(set) var actionError: String?
    public var path: [TodayRoute] = []

    /// Recipes discarded with a swipe in this session. Cleared when the filters change.
    private var discardedIds: Set<String> = []
    /// Guards against an older, slower load overwriting a newer one.
    private var loadGeneration = 0

    private let rankRecipes: RankRecipesUseCase
    private let recordMealSelection: RecordMealSelectionUseCase
    private let now: @Sendable () -> Date

    public init(
        rankRecipes: RankRecipesUseCase,
        recordMealSelection: RecordMealSelectionUseCase,
        // No effort limit until Today has a filter control: every recipe is ranked and shown (ADR 0011).
        filters: UserFilters = UserFilters(lazinessLevel: 5, timingPreference: .now, cravingMode: false),
        now: @escaping @Sendable () -> Date
    ) {
        self.rankRecipes = rankRecipes
        self.recordMealSelection = recordMealSelection
        self.filters = filters
        self.now = now
    }

    /// Ranked recipes still on the deck (loaded minus discarded).
    public var visibleRecipes: [RecipeRankingResult] {
        (state.value ?? []).filter { !discardedIds.contains($0.id) }
    }

    /// The visible recipes in their three groups, skipping empty ones. In craving mode the pantry does not order
    /// the list (ADR 0011), so there are no groups: `nil`, and the view shows `visibleRecipes` as they come.
    public var sections: [TodaySectionRows]? {
        guard !filters.cravingMode else { return nil }
        let grouped = Dictionary(grouping: visibleRecipes) { TodaySection(tier: $0.availabilityTier) }
        return TodaySection.allCases.compactMap { section in
            grouped[section].map { TodaySectionRows(section: section, recipes: $0) }
        }
    }

    /// True when recipes are listed but none uses anything at home: Today then suggests filling the pantry.
    /// Not shown in craving mode, which ignores the pantry on purpose.
    public var showsEmptyPantryHint: Bool {
        !filters.cravingMode && !visibleRecipes.isEmpty && visibleRecipes.allSatisfy { $0.matchPercentage == 0 }
    }

    /// Up to three reasons to show on the recipe card (ADR 0009).
    public func badges(for result: RecipeRankingResult) -> [ReasonBadge] {
        ReasonBadge.badges(for: result)
    }

    public func load() async {
        loadGeneration += 1
        let generation = loadGeneration
        if state.value == nil { state = .loading }
        do {
            let results = try await rankRecipes.execute(filters: filters)
            guard generation == loadGeneration else { return }
            state = .loaded(results)
        } catch {
            guard generation == loadGeneration else { return }
            state = .failed(message: "No se han podido cargar las recetas.")
        }
    }

    public func updateFilters(_ newFilters: UserFilters) async {
        guard newFilters != filters else { return }
        filters = newFilters
        discardedIds = []
        await load()
    }

    /// Swipe left: hide the recipe for the rest of the session.
    public func discard(_ result: RecipeRankingResult) {
        discardedIds.insert(result.id)
    }

    /// Swipe right: record the choice (feeds the variety signal) and open the recipe.
    public func choose(_ result: RecipeRankingResult) async {
        do {
            try await recordMealSelection.execute(recipeId: result.id, at: now())
            actionError = nil
            path.append(.recipeDetail(recipeId: result.id))
        } catch {
            actionError = "No se ha podido guardar tu elección."
        }
    }
}
