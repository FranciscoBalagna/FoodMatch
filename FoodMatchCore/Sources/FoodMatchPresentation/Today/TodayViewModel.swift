import Foundation
import Observation
import FoodMatchDomain

/// "Today" tab: ranked recipes the user swipes through one card at a time, or sees as a list (ADR 0012).
@Observable
@MainActor
public final class TodayViewModel {
    public private(set) var state: LoadState<[RecipeRankingResult]> = .idle
    public private(set) var filters: UserFilters
    /// Error from the last user action (choose a recipe). Loading errors go to `state`.
    public private(set) var actionError: String?
    /// `true` while a choice is being saved. Further choices are ignored until it finishes, so a double tap
    /// cannot record the same meal twice or open the recipe twice.
    public private(set) var isSavingChoice = false
    public var path: [TodayRoute] = []
    /// Cards (default) or the grouped list.
    public var displayMode: TodayDisplayMode = .cards

    /// Recipes discarded with a swipe in this session. Cleared when the filters change.
    private var discardedIds: Set<String> = []
    /// Discards in order, so the last one can be undone.
    private var discardHistory: [String] = []
    /// Recipes chosen from the deck in this session: they leave the deck, and «Deshacer» does not bring them back.
    private var chosenIds: Set<String> = []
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

    /// Ranked recipes still on the deck (loaded minus discarded and chosen).
    public var visibleRecipes: [RecipeRankingResult] {
        (state.value ?? []).filter { !discardedIds.contains($0.id) && !chosenIds.contains($0.id) }
    }

    /// Every loaded recipe, discarded or not: the list is the full overview, discards only thin the deck.
    public var allRecipes: [RecipeRankingResult] { state.value ?? [] }

    /// All recipes in their three groups, skipping empty ones. In craving mode the pantry does not order
    /// the list (ADR 0011), so there are no groups: `nil`, and the view shows `allRecipes` as they come.
    public var sections: [TodaySectionRows]? {
        guard !filters.cravingMode else { return nil }
        let grouped = Dictionary(grouping: allRecipes) { TodaySection(tier: $0.availabilityTier) }
        return TodaySection.allCases.compactMap { section in
            grouped[section].map { TodaySectionRows(section: section, recipes: $0) }
        }
    }

    /// The card on top of the deck: the best-ranked recipe not discarded yet.
    public var currentCard: RecipeCard? {
        visibleRecipes.first.map(RecipeCard.init(result:))
    }

    /// The cards right under the top one, for the stacked look. At most `count`.
    public func upcomingCards(count: Int = 2) -> [RecipeCard] {
        visibleRecipes.dropFirst().prefix(max(count, 0)).map(RecipeCard.init(result:))
    }

    /// Cards left in the deck, the top one included.
    public var remainingCount: Int { visibleRecipes.count }

    /// «3 de 15»: position of the top card in the whole deck. `nil` when there is no card.
    public var deckPosition: String? {
        let total = allRecipes.count
        guard total > 0, remainingCount > 0 else { return nil }
        return "\(total - remainingCount + 1) de \(total)"
    }

    /// The deck ran out because everything was discarded (not because there are no recipes).
    public var isDeckFinished: Bool {
        visibleRecipes.isEmpty && !allRecipes.isEmpty
    }

    public var canUndo: Bool { !discardHistory.isEmpty }

    /// The card of a loaded recipe, discarded or not (the recipe screen opens it after choosing).
    public func card(recipeId: String) -> RecipeCard? {
        allRecipes.first { $0.id == recipeId }.map(RecipeCard.init(result:))
    }

    /// True when recipes are listed but none uses anything at home: Today then suggests filling the pantry.
    /// Not shown in craving mode, which ignores the pantry on purpose.
    public var showsEmptyPantryHint: Bool {
        !filters.cravingMode && !allRecipes.isEmpty && allRecipes.allSatisfy { $0.matchPercentage == 0 }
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
        discardHistory = []
        chosenIds = []
        await load()
    }

    /// Swipe left: hide the recipe for the rest of the session. «Hoy no» is only for today: it is not
    /// recorded in the history and does not touch variety, so the recipe comes back tomorrow (ADR 0012).
    public func discard(_ result: RecipeRankingResult) {
        discard(recipeId: result.id)
    }

    /// Swipe left on the card with this id ("Hoy no").
    public func discard(recipeId: String) {
        guard discardedIds.insert(recipeId).inserted else { return }
        discardHistory.append(recipeId)
    }

    /// Brings back the last discarded card on top of the deck.
    public func undoDiscard() {
        guard let last = discardHistory.popLast() else { return }
        discardedIds.remove(last)
    }

    /// Shuffles nothing: puts every discarded and chosen card back, in ranking order.
    public func restartDeck() {
        discardedIds = []
        discardHistory = []
        chosenIds = []
    }

    public func dismissActionError() {
        actionError = nil
    }

    /// Swipe right on the card with this id ("¡Esta!"): like `choose`, and the card leaves the deck,
    /// so the next one is on top when the user comes back. If saving fails, the card stays.
    /// Returns whether it was saved: `false` also when another choice is still being saved.
    @discardableResult
    public func accept(recipeId: String) async -> Bool {
        guard !isSavingChoice, !chosenIds.contains(recipeId),
              let result = allRecipes.first(where: { $0.id == recipeId }) else { return false }
        let saved = await choose(result)
        if saved {
            chosenIds.insert(recipeId)
        }
        return saved
    }

    /// Tap in the list: record the choice and open the recipe. The deck is left as it is.
    public func choose(recipeId: String) async {
        guard let result = allRecipes.first(where: { $0.id == recipeId }) else { return }
        await choose(result)
    }

    /// Record the choice (feeds the variety signal) and open the recipe. Returns whether it was saved.
    /// Ignored (returns `false`) while another choice is being saved.
    @discardableResult
    public func choose(_ result: RecipeRankingResult) async -> Bool {
        guard !isSavingChoice else { return false }
        isSavingChoice = true
        defer { isSavingChoice = false }
        do {
            try await recordMealSelection.execute(recipeId: result.id, at: now())
            actionError = nil
            path.append(.recipeDetail(recipeId: result.id))
            return true
        } catch {
            actionError = "No se ha podido guardar tu elección."
            return false
        }
    }
}

/// How the Today tab shows the ranking.
public enum TodayDisplayMode: String, CaseIterable, Hashable, Sendable {
    case cards
    case list
}
