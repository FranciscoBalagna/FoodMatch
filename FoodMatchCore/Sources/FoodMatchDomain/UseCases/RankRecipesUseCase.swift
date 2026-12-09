import Foundation

public struct RankRecipesUseCase: Sendable {
    private let recipeRepository: any RecipeRepository
    private let ingredientRepository: any IngredientRepository
    private let pantryRepository: any PantryRepository
    private let mealHistoryRepository: any MealHistoryRepository
    private let strategyProvider: any RecipeScoringStrategyProvider
    /// Sin cravingMode, no mostramos recetas por debajo de este % de coincidencia con la despensa.
    private let minimumMatchPercentageWhenNotCraving: Double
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
        minimumMatchPercentageWhenNotCraving: Double = 0.75,
        historyLookbackDays: Double = 30,
        now: @escaping @Sendable () -> Date = { .now },
        calendar: Calendar = .current
    ) {
        self.recipeRepository = recipeRepository
        self.ingredientRepository = ingredientRepository
        self.pantryRepository = pantryRepository
        self.mealHistoryRepository = mealHistoryRepository
        self.strategyProvider = strategyProvider
        self.minimumMatchPercentageWhenNotCraving = minimumMatchPercentageWhenNotCraving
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

            // Sin modo antojo, exigimos un mínimo real de coincidencia con la despensa.
            if !filters.cravingMode && matchPercentage < minimumMatchPercentageWhenNotCraving {
                return nil
            }

            let context = RecipeScoringContext(
                recipe: recipe,
                ingredientsById: ingredientsById,
                activeIds: activeSet,
                fridgeExpirationByIngredientId: fridgeExpirations,
                matchPercentage: matchPercentage,
                lastSelectedAt: lastSelectionByRecipe[recipe.id],
                now: now,
                calendar: calendar
            )

            let weightedScore = activeStrategies.reduce(0.0) { $0 + $1.weight * $1.score(for: context) }
            let normalizedScore = totalWeight > 0 ? weightedScore / totalWeight : 0

            return RecipeRankingResult(
                recipe: recipe,
                score: normalizedScore,
                matchPercentage: matchPercentage,
                missingIngredientIds: missingIds,
                isFullyAvailable: missingIds.isEmpty
            )
        }

        return results.sorted(by: Self.rankingOrder)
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
