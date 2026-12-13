import Foundation
import Testing
@testable import FoodMatchDomain
import FoodMatchTestSupport

@Suite("Starter recipes")
struct SeedStarterRecipesUseCaseTests {
    private func makeSUT(
        recipes: InMemoryRecipeRepository = InMemoryRecipeRepository(),
        ingredients: [Ingredient] = StarterCatalog.ingredients,
        onboarding: InMemoryOnboardingStateRepository = InMemoryOnboardingStateRepository(seeded: true)
    ) -> SeedStarterRecipesUseCase {
        SeedStarterRecipesUseCase(
            recipeRepository: recipes,
            ingredientRepository: InMemoryIngredientRepository(ingredients: ingredients),
            onboardingState: onboarding
        )
    }

    @Test("The 15 sample recipes only use the starter catalogue and cover every effort level")
    func recipesAreCoherent() {
        let recipes = StarterRecipes.recipes
        let catalog = Dictionary(uniqueKeysWithValues: StarterCatalog.ingredients.map { ($0.id, $0) })

        #expect(recipes.count == 15)
        #expect(Set(recipes.map(\.id)).count == 15)
        #expect(recipes.allSatisfy { recipe in recipe.ingredientIds.allSatisfy { catalog[$0] != nil } })
        #expect(recipes.allSatisfy { (3...4).contains($0.ingredientIds.count) })
        #expect(Set(recipes.map(\.lazinessLevel)) == Set(1...5))
        // Variety for the ranking and its badges: frozen products, very perishable ones and freezable dishes.
        let usesFrozen = recipes.filter { recipe in
            recipe.ingredientIds.contains { catalog[$0]?.category == StarterCatalog.frozenCategory }
        }
        let usesOneDayFresh = recipes.filter { recipe in
            recipe.ingredientIds.contains { (catalog[$0]?.defaultShelfLifeDays ?? .max) <= 2 }
        }
        #expect(usesFrozen.count >= 2)
        #expect(usesOneDayFresh.count >= 3)
        #expect(recipes.contains { $0.isFreezerFriendly })
        #expect(recipes.contains { !$0.isFreezerFriendly })
    }

    @Test("Seeds the sample recipes once")
    func seedsOnce() async throws {
        let recipes = InMemoryRecipeRepository()
        let onboarding = InMemoryOnboardingStateRepository(seeded: true)
        let sut = makeSUT(recipes: recipes, onboarding: onboarding)

        #expect(try await sut.execute() == 15)
        #expect(try await recipes.fetchAll().map(\.id) == StarterRecipes.recipes.map(\.id))
        #expect(await onboarding.recipesSeeded)
        #expect(try await sut.execute() == 0)
        #expect(try await recipes.fetchAll().count == 15)
    }

    @Test("A fresh install seeds the catalogue and then all 15 recipes, with every ingredient found")
    func firstLaunchSeedsCatalogThenRecipes() async throws {
        // Same order as the app at launch: catalogue first, then recipes (AppDependencies.seedStarterContentIfNeeded).
        let ingredients = InMemoryIngredientRepository(ingredients: [])
        let recipes = InMemoryRecipeRepository()
        let onboarding = InMemoryOnboardingStateRepository()

        let catalogSeeded = try await SeedStarterCatalogUseCase(ingredientRepository: ingredients, onboardingState: onboarding).execute()
        let recipeCount = try await SeedStarterRecipesUseCase(
            recipeRepository: recipes, ingredientRepository: ingredients, onboardingState: onboarding
        ).execute()

        #expect(catalogSeeded)
        #expect(recipeCount == 15)
        let seeded = try await recipes.fetchAll()
        #expect(Set(seeded.map(\.id)) == Set(StarterRecipes.recipes.map(\.id)))
        let catalogIds = Set(try await ingredients.fetchAll().map(\.id))
        #expect(catalogIds.count == StarterCatalog.ingredients.count)
        for recipe in seeded {
            let unknown = recipe.ingredientIds.filter { !catalogIds.contains($0) }
            #expect(unknown.isEmpty, "\(recipe.id) uses ingredients missing from the catalogue: \(unknown)")
        }
        #expect(await onboarding.hasSeededCatalog())
        #expect(await onboarding.hasSeededRecipes())
    }

    @Test("Recipes seeded before the catalogue would be skipped, so the order matters")
    func recipesBeforeCatalogLoadNothing() async throws {
        let ingredients = InMemoryIngredientRepository(ingredients: [])
        let recipes = InMemoryRecipeRepository()
        let onboarding = InMemoryOnboardingStateRepository()

        let recipeCount = try await SeedStarterRecipesUseCase(
            recipeRepository: recipes, ingredientRepository: ingredients, onboardingState: onboarding
        ).execute()

        #expect(recipeCount == 0)
        #expect(try await recipes.fetchAll().isEmpty)
    }

    @Test("Users who already have recipes do not get the samples")
    func existingRecipes() async throws {
        let own = Fixtures.recipe("own", ["eggs"])
        let recipes = InMemoryRecipeRepository(recipes: [own])
        let onboarding = InMemoryOnboardingStateRepository(seeded: true)

        #expect(try await makeSUT(recipes: recipes, onboarding: onboarding).execute() == 0)
        #expect(try await recipes.fetchAll() == [own])
        #expect(await onboarding.recipesSeeded)
    }

    @Test("A sample whose ingredient was deleted from the catalogue is skipped")
    func skipsRecipesWithMissingIngredients() async throws {
        let recipes = InMemoryRecipeRepository()
        let catalogWithoutAvocado = StarterCatalog.ingredients.filter { $0.id != "avocado" }

        #expect(try await makeSUT(recipes: recipes, ingredients: catalogWithoutAvocado).execute() == 14)
        #expect(try await recipes.fetch(id: "starter_avocado_toast") == nil)
    }

    @Test("Once marked as seeded, nothing is loaded again even with no recipes")
    func noReseed() async throws {
        let recipes = InMemoryRecipeRepository()
        let sut = makeSUT(recipes: recipes, onboarding: InMemoryOnboardingStateRepository(seeded: true, recipesSeeded: true))
        #expect(try await sut.execute() == 0)
        #expect(try await recipes.fetchAll().isEmpty)
    }

    @Test("With a few things in the fridge, the samples give a ranking with reasons")
    func samplesProduceARanking() async throws {
        let pantry = PantryState(items: [
            Fixtures.item("avocado", expiresIn: 1),
            Fixtures.item("bread", expiresIn: 3),
            Fixtures.item("eggs", expiresIn: 15),
            Fixtures.item("pasta"),
            Fixtures.item("bacon", expiresIn: 6),
            Fixtures.item("cheese_cured", expiresIn: 20)
        ])
        let rank = Fixtures.useCase(recipes: StarterRecipes.recipes, pantry: pantry, ingredients: StarterCatalog.ingredients)

        let results = try await rank.execute(filters: Fixtures.filters())

        // All 15 are ranked: the two complete ones first, then the rest, each saying what is missing.
        #expect(results.count == 15)
        #expect(results.prefix(2).map(\.recipe.id) == ["starter_avocado_toast", "starter_carbonara"])
        let toast = try #require(results.first)
        #expect(toast.reasons.contains { if case .expiresSoon = $0 { true } else { false } })
        for result in results.dropFirst(2) {
            #expect(!result.isFullyAvailable)
            guard case .missingIngredients(_, let count)? = result.reasons.first else {
                Issue.record("\(result.recipe.id) does not lead with what is missing")
                continue
            }
            #expect(count == result.missingIngredientIds.count)
        }
    }
}
