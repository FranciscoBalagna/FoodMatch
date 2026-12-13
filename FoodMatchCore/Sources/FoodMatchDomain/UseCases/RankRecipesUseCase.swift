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
        let atHomeSet = pantry.usableIngredientIds(in: [.fridge, .freezer], asOf: now, calendar: calendar)
        let availableSet: Set<String> = filters.timingPreference == .now ? activeSet : atHomeSet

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

            // La coincidencia (y con ella el score) cuenta lo que vale según NOW o TOMORROW.
            let notAvailableCount = recipe.ingredientIds.filter { !availableSet.contains($0) }.count
            let matchPercentage = Double(recipe.ingredientIds.count - notAvailableCount) / Double(recipe.ingredientIds.count)
            // Para explicar y agrupar se separa lo que no hay en casa de lo que solo está congelado (ADR 0011).
            let missingIds = recipe.ingredientIds.filter { !atHomeSet.contains($0) }
            let toThawIds = recipe.ingredientIds.filter { atHomeSet.contains($0) && !activeSet.contains($0) }
            let mustThawBeforeCooking = filters.timingPreference == .now && !toThawIds.isEmpty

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
                ingredientIdsToThaw: toThawIds,
                isFullyAvailable: missingIds.isEmpty && !mustThawBeforeCooking,
                availabilityTier: Self.availabilityTier(missingCount: missingIds.count, mustThaw: mustThawBeforeCooking),
                reasons: Self.reasons(
                    from: contributions,
                    context: context,
                    availability: Self.availabilityReasons(missingIds: missingIds, toThawIds: toThawIds,
                                                           ingredientsById: ingredientsById)
                ),
                ingredients: recipe.ingredientIds.compactMap { ingredientsById[$0].map(ReasonIngredient.init) }
            )
        }

        // En modo antojo la despensa no ordena: solo el score (ADR 0011).
        let byTier = !filters.cravingMode
        return results.sorted { Self.rankingOrder($0, $1, byTier: byTier) }
    }

    /// 0: se puede hacer ya · 1: hay que descongelar antes · 2, 3, 4: faltan 1, 2 o 3 · 5: faltan 4 o más.
    static func availabilityTier(missingCount: Int, mustThaw: Bool) -> Int {
        if missingCount > 0 { return 1 + min(missingCount, 4) }
        return mustThaw ? 1 : 0
    }

    /// What the pantry says about a recipe, whatever strategies are active: what is missing, what to thaw,
    /// or that everything is at home.
    static func availabilityReasons(
        missingIds: [String],
        toThawIds: [String],
        ingredientsById: [String: Ingredient]
    ) -> (pinned: [RankingReason], trailing: [RankingReason]) {
        var pinned: [RankingReason] = []
        if !missingIds.isEmpty {
            let named = missingIds.compactMap { ingredientsById[$0].map(ReasonIngredient.init) }
            pinned.append(.missingIngredients(named: named, count: missingIds.count))
        }
        let toThaw = toThawIds.compactMap { ingredientsById[$0].map(ReasonIngredient.init) }
        if !toThaw.isEmpty { pinned.append(.needsThawing(toThaw)) }
        return (pinned, missingIds.isEmpty ? [.allIngredientsAvailable] : [])
    }

    /// Reasons of every strategy, from the one that added most to the score to the one that added least.
    /// Ties keep the provider's order, so the result is deterministic (ADR 0009).
    /// Exception (ADR 0011): what is missing and what to thaw always go first, so the card never hides them,
    /// and "everything at home" goes last, so it does not push out more useful reasons.
    static func reasons(
        from contributions: [(strategy: any RecipeScoringStrategy, value: Double)],
        context: RecipeScoringContext,
        availability: (pinned: [RankingReason], trailing: [RankingReason]) = ([], [])
    ) -> [RankingReason] {
        let byContribution = contributions.enumerated()
            .sorted { $0.element.value != $1.element.value ? $0.element.value > $1.element.value : $0.offset < $1.offset }
            .flatMap { $0.element.strategy.reasons(for: context) }
        return availability.pinned + byContribution + availability.trailing
    }

    /// Orden total y determinista: primero el grupo de disponibilidad (ADR 0011, salvo en modo antojo) y,
    /// dentro de cada grupo, score, más ingredientes en casa, nombre e id (ADR 0007).
    static func rankingOrder(_ lhs: RecipeRankingResult, _ rhs: RecipeRankingResult) -> Bool {
        rankingOrder(lhs, rhs, byTier: true)
    }

    static func rankingOrder(_ lhs: RecipeRankingResult, _ rhs: RecipeRankingResult, byTier: Bool) -> Bool {
        if byTier, lhs.availabilityTier != rhs.availabilityTier { return lhs.availabilityTier < rhs.availabilityTier }
        if lhs.score != rhs.score { return lhs.score > rhs.score }
        if lhs.matchPercentage != rhs.matchPercentage { return lhs.matchPercentage > rhs.matchPercentage }
        let byName = lhs.recipe.name.compare(rhs.recipe.name, options: [.caseInsensitive, .diacriticInsensitive])
        if byName != .orderedSame { return byName == .orderedAscending }
        return lhs.recipe.id < rhs.recipe.id
    }
}

