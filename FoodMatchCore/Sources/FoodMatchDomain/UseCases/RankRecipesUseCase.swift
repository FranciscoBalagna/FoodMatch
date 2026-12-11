import Foundation

public struct RankRecipesUseCase: Sendable {
    private let recipeRepository: any RecipeRepository
    private let ingredientRepository: any IngredientRepository
    private let pantryRepository: any PantryRepository
    private let mealHistoryRepository: any MealHistoryRepository
    private let strategyProvider: any RecipeScoringStrategyProvider
    /// Ventana de historial a considerar para el cálculo de variedad.
    private let historyLookbackDays: Double
    /// Reloj inyectable: el dominio nunca lee `Date.now` directamente, así los tests son deterministas.
    private let now: @Sendable () -> Date
    /// Calendario con el que se cuentan los días hasta la caducidad (zona horaria del usuario).
    private let calendar: Calendar

    public init(
        recipeRepository: any RecipeRepository,
        ingredientRepository: any IngredientRepository,
        pantryRepository: any PantryRepository,
        mealHistoryRepository: any MealHistoryRepository,
        strategyProvider: any RecipeScoringStrategyProvider = DefaultRecipeScoringStrategyProvider(),
        historyLookbackDays: Double = 30,
        now: @escaping @Sendable () -> Date = { .now },
        calendar: Calendar = .current
    ) {
        self.recipeRepository = recipeRepository
        self.ingredientRepository = ingredientRepository
        self.pantryRepository = pantryRepository
        self.mealHistoryRepository = mealHistoryRepository
        self.strategyProvider = strategyProvider
        self.historyLookbackDays = historyLookbackDays
        self.now = now
        self.calendar = calendar
    }

    public func execute(filters: UserFilters) async throws -> [RecipeRankingResult] {
        let now = self.now()
        async let recipesTask = recipeRepository.fetchAll()
        async let ingredientsTask = ingredientRepository.fetchAll()
        async let pantryTask = pantryRepository.current()
        async let historyTask = mealHistoryRepository.entries(
            since: now.addingTimeInterval(-historyLookbackDays * 86_400)
        )
        let (allRecipes, allIngredients, pantry, history) = try await (recipesTask, ingredientsTask, pantryTask, historyTask)

        // Un id repetido en el catálogo no debe tumbar la app: nos quedamos con el primero.
        let ingredientsById = Dictionary(allIngredients.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

        // Lo caducado no cuenta como disponible: no se recomienda cocinar con ello.
        let activeSet = pantry.usableIngredientIds(in: [.fridge], asOf: now, calendar: calendar)
        let fridgeExpirations = pantry.earliestFridgeExpirationByIngredientId(asOf: now, calendar: calendar)

        // NOW: solo lo que ya está en la nevera. TOMORROW: también lo congelado (da tiempo a descongelar).
        let availableSet: Set<String> = filters.timingPreference == .now
            ? activeSet
            : pantry.usableIngredientIds(in: [.fridge, .freezer], asOf: now, calendar: calendar)

        // Última vez que se cocinó cada receta, para el VarietyScorer.
        let lastSelectionByRecipe: [String: Date] = history.reduce(into: [:]) { partial, entry in
            if let current = partial[entry.recipeId], current > entry.selectedAt { return }
            partial[entry.recipeId] = entry.selectedAt
        }

        let activeStrategies = strategyProvider.strategies(cravingMode: filters.cravingMode)
        let totalWeight = activeStrategies.reduce(0) { $0 + $1.weight }

        let results: [RecipeRankingResult] = allRecipes.compactMap { recipe in
            // Filtro duro de esfuerzo: nunca se muestra algo por encima de lo que el usuario puede dar hoy.
            // Se aplica SIEMPRE, incluso en cravingMode — el antojo no cambia cuánta energía tienes.
            guard recipe.lazinessLevel <= filters.lazinessLevel else { return nil }
            guard !recipe.ingredientIds.isEmpty else { return nil } // datos corruptos, se descarta

            let missingIds = recipe.ingredientIds.filter { !availableSet.contains($0) }
            let matchPercentage = Double(recipe.ingredientIds.count - missingIds.count) / Double(recipe.ingredientIds.count)

            // No hay mínimo de coincidencia: se muestran todas las recetas y la disponibilidad solo las ordena (ADR 0011).

            let context = RecipeScoringContext(
                recipe: recipe,
                ingredientsById: ingredientsById,
                activeIds: activeSet,
                availableIds: availableSet,
                fridgeExpirationByIngredientId: fridgeExpirations,
                matchPercentage: matchPercentage,
                lastSelectedAt: lastSelectionByRecipe[recipe.id],
                now: now,
                calendar: calendar
            )

            let contributions = activeStrategies.map { (strategy: $0, value: $0.weight * $0.score(for: context)) }
            let weightedScore = contributions.reduce(0.0) { $0 + $1.value }
            let normalizedScore = totalWeight > 0 ? weightedScore / totalWeight : 0

            return RecipeRankingResult(
                recipe: recipe,
                score: normalizedScore,
                matchPercentage: matchPercentage,
                missingIngredientIds: missingIds,
                isFullyAvailable: missingIds.isEmpty,
                reasons: Self.reasons(from: contributions, context: context)
            )
        }

        return results.sorted(by: Self.rankingOrder)
    }

    /// Reasons of every strategy, from the one that added most to the score to the one that added least.
    /// Ties keep the provider's order, so the result is deterministic (ADR 0009).
    /// Exception (ADR 0011): what is missing always goes first, so the card never hides it.
    static func reasons(
        from contributions: [(strategy: any RecipeScoringStrategy, value: Double)],
        context: RecipeScoringContext
    ) -> [RankingReason] {
        contributions.enumerated()
            .sorted { $0.element.value != $1.element.value ? $0.element.value > $1.element.value : $0.offset < $1.offset }
            .flatMap { $0.element.strategy.reasons(for: context) }
            .stablePartitioned(firstWhere: { if case .missingIngredients = $0 { true } else { false } })
    }

    /// Orden total y determinista (ADR 0007):
    /// score, después más ingredientes en casa, después nombre y, como último recurso, id.
    static func rankingOrder(_ lhs: RecipeRankingResult, _ rhs: RecipeRankingResult) -> Bool {
        if lhs.score != rhs.score { return lhs.score > rhs.score }
        if lhs.matchPercentage != rhs.matchPercentage { return lhs.matchPercentage > rhs.matchPercentage }
        let byName = lhs.recipe.name.compare(rhs.recipe.name, options: [.caseInsensitive, .diacriticInsensitive])
        if byName != .orderedSame { return byName == .orderedAscending }
        return lhs.recipe.id < rhs.recipe.id
    }
}

private extension Array {
    /// The elements that match first, then the rest, both keeping their order.
    func stablePartitioned(firstWhere matches: (Element) -> Bool) -> [Element] {
        filter(matches) + filter { !matches($0) }
    }
}
