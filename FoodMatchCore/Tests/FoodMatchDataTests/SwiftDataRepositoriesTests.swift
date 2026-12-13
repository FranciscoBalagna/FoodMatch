#if !os(Linux)
import Foundation
import Testing
import SwiftData
import FoodMatchDomain
@testable import FoodMatchData

/// Saves and reads every entity through the real SwiftData repositories, on an in-memory container.
/// macOS only: SwiftData does not exist on Linux, so this target is not built there.
@Suite("SwiftData repositories")
struct SwiftDataRepositoriesTests {
    private let container: ModelContainer
    private let repositories: SwiftDataRepositories
    private let day = Date(timeIntervalSinceReferenceDate: 820_000_000)

    init() throws {
        container = try FoodMatchPersistence.makeContainer(inMemory: true)
        repositories = SwiftDataRepositories(modelContainer: container)
    }

    private func ingredient(_ id: String, archived: Bool = false) -> Ingredient {
        Ingredient(id: id, name: id.capitalized, category: "Fridge", expirationType: .high,
                   isFreezerFriendly: true, defaultShelfLifeDays: 5, isArchived: archived)
    }

    private func unit(_ id: String, of ingredientId: String, in location: StorageLocation = .fridge, expiresIn days: Double? = 3) -> PantryItem {
        PantryItem(id: id, ingredientId: ingredientId, location: location, addedAt: day,
                   expiresAt: days.map { day.addingTimeInterval($0 * 86_400) })
    }

    // MARK: - Ingredients

    @Test("Ingredients: save, read every field back, update in place and remove")
    func ingredients() async throws {
        let repo = repositories.ingredients
        let eggs = Ingredient(id: "eggs", name: "Huevos", category: "Nevera", expirationType: .high,
                              isFreezerFriendly: false, defaultShelfLifeDays: 21)
        let rice = Ingredient(id: "rice", name: "Arroz", category: "Despensa", expirationType: .durable, isFreezerFriendly: false)

        try await repo.upsert(eggs)
        try await repo.upsert(rice)
        #expect(try await repo.fetchAll() == [rice, eggs]) // sorted by name
        #expect(try await repo.fetch(byIds: ["eggs", "unknown"]) == [eggs])

        let renamed = Ingredient(id: "eggs", name: "Huevos camperos", category: "Nevera", expirationType: .high,
                                 isFreezerFriendly: false, defaultShelfLifeDays: 21, isArchived: true)
        try await repo.upsert(renamed)
        #expect(try await repo.fetchAll().count == 2) // same id: updated, not duplicated
        #expect(try await repo.fetch(byIds: ["eggs"]) == [renamed])

        try await repo.remove(id: "rice", archive: false)
        try await repo.remove(id: "rice", archive: false) // removing twice is harmless
        #expect(try await repo.fetchAll() == [renamed])
    }

    @Test("Removing an ingredient deletes its pantry units and the ingredient in one go")
    func removeDeletes() async throws {
        try await repositories.ingredients.upsert(ingredient("spinach"))
        try await repositories.ingredients.upsert(ingredient("eggs"))
        try await repositories.pantry.add(unit("u1", of: "spinach"))
        try await repositories.pantry.add(unit("u2", of: "spinach", in: .freezer, expiresIn: nil))
        try await repositories.pantry.add(unit("u3", of: "eggs"))

        try await repositories.ingredients.remove(id: "spinach", archive: false)

        #expect(try await repositories.ingredients.fetchAll().map(\.id) == ["eggs"])
        #expect(try await repositories.pantry.current().items.map(\.id) == ["u3"])
    }

    @Test("Removing an ingredient used by a recipe archives it and still deletes its units")
    func removeArchives() async throws {
        try await repositories.ingredients.upsert(ingredient("spinach"))
        try await repositories.pantry.add(unit("u1", of: "spinach"))

        try await repositories.ingredients.remove(id: "spinach", archive: true)

        #expect(try await repositories.ingredients.fetchAll() == [ingredient("spinach", archived: true)])
        #expect(try await repositories.pantry.current().items.isEmpty)
    }

    @Test("Removing an unknown ingredient changes nothing")
    func removeUnknown() async throws {
        try await repositories.ingredients.upsert(ingredient("eggs"))
        try await repositories.pantry.add(unit("u1", of: "eggs"))

        try await repositories.ingredients.remove(id: "unknown", archive: false)

        #expect(try await repositories.ingredients.fetchAll().map(\.id) == ["eggs"])
        #expect(try await repositories.pantry.current().items.map(\.id) == ["u1"])
    }

    @Test("Deleting through the use case leaves no orphan pantry units")
    func deleteUseCase() async throws {
        try await repositories.ingredients.upsert(ingredient("spinach"))
        try await repositories.ingredients.upsert(ingredient("eggs"))
        try await repositories.recipes.upsert(Recipe(id: "omelette", name: "Tortilla", ingredientIds: ["eggs"],
                                                     category: "Main", lazinessLevel: 2, isFreezerFriendly: false))
        try await repositories.pantry.add(unit("u1", of: "spinach"))
        try await repositories.pantry.add(unit("u2", of: "eggs"))
        let delete = DeleteIngredientUseCase(ingredientRepository: repositories.ingredients, recipeRepository: repositories.recipes)

        #expect(try await delete.execute(ingredientId: "spinach") == .deleted)
        #expect(try await delete.execute(ingredientId: "eggs") == .archived(recipeCount: 1))

        #expect(try await repositories.ingredients.fetchAll() == [ingredient("eggs", archived: true)])
        #expect(try await repositories.pantry.current().items.isEmpty)
    }

    @Test("If the save fails after units and ingredient are staged, nothing changes", arguments: [false, true])
    func removeRollsBackOnSaveFailure(archive: Bool) async throws {
        try await repositories.ingredients.upsert(ingredient("spinach"))
        try await repositories.pantry.add(unit("u1", of: "spinach"))
        try await repositories.pantry.add(unit("u2", of: "spinach", in: .freezer, expiresIn: nil))
        struct SaveFailed: Error {}

        // The same code the repository runs, on its own context, with a save that fails once everything is staged.
        let context = ModelContext(container)
        #expect(throws: SaveFailed.self) {
            try IngredientRemoval.remove(id: "spinach", archive: archive, in: context) { staged in
                #expect(staged.hasChanges) // the deletes (and the archive flag) are pending
                throw SaveFailed()
            }
        }

        // The context dropped its pending changes: a later save on it writes nothing.
        #expect(!context.hasChanges)
        try context.save()
        // Seen from the context itself and from the other repositories, everything is as it was.
        #expect(try context.fetchCount(FetchDescriptor<PantryItemEntity>()) == 2)
        #expect(try context.fetch(FetchDescriptor<IngredientEntity>()).map(\.isArchived) == [false])
        #expect(try await repositories.ingredients.fetchAll() == [ingredient("spinach")])
        #expect(Set(try await repositories.pantry.current().items.map(\.id)) == ["u1", "u2"])
    }

    // MARK: - Recipes

    @Test("Recipes: save, read every field back and update in place")
    func recipes() async throws {
        let repo = repositories.recipes
        let toast = Recipe(id: "toast", name: "Tostada", photoUri: "photo.jpg", url: "https://example.com/toast",
                           ingredientIds: ["bread", "avocado"], category: "Breakfast", lazinessLevel: 1, isFreezerFriendly: false)
        let stew = Recipe(id: "stew", name: "Guiso", ingredientIds: ["beef", "potato", "carrot"],
                          category: "Main", lazinessLevel: 4, isFreezerFriendly: true)

        try await repo.upsert(toast)
        try await repo.upsert(stew)
        #expect(try await repo.fetchAll() == [stew, toast]) // sorted by name
        #expect(try await repo.fetch(id: "toast") == toast)
        #expect(try await repo.fetch(id: "unknown") == nil)

        let updated = Recipe(id: "toast", name: "Tostada con huevo", ingredientIds: ["bread", "avocado", "eggs"],
                             category: "Breakfast", lazinessLevel: 2, isFreezerFriendly: false)
        try await repo.upsert(updated)
        #expect(try await repo.fetchAll().count == 2)
        #expect(try await repo.fetch(id: "toast") == updated)
    }

    // MARK: - Pantry

    @Test("Pantry: add, update the date, freeze, thaw with a new date and remove")
    func pantry() async throws {
        let repo = repositories.pantry
        let first = unit("u1", of: "milk", expiresIn: 2)
        let second = PantryItem(id: "u2", ingredientId: "bread", location: .fridge,
                                addedAt: day.addingTimeInterval(60), expiresAt: nil)

        try await repo.add(second)
        try await repo.add(first)
        #expect(try await repo.current().items == [first, second]) // sorted by date added

        var corrected = first
        corrected.expiresAt = day.addingTimeInterval(5 * 86_400)
        try await repo.update(corrected)
        #expect(try await repo.current().items.first == corrected)

        try await repo.moveToFreezer(itemId: "u1")
        let frozen = try #require(try await repo.current().items.first(where: { $0.id == "u1" }))
        #expect(frozen.location == .freezer)
        #expect(frozen.expiresAt == corrected.expiresAt) // the date is kept while frozen

        let thawedDate = day.addingTimeInterval(86_400)
        try await repo.moveToFridge(itemId: "u1", expiresAt: thawedDate)
        let thawed = try #require(try await repo.current().items.first(where: { $0.id == "u1" }))
        #expect(thawed.location == .fridge)
        #expect(thawed.expiresAt == thawedDate)

        try await repo.remove(itemId: "u1")
        try await repo.remove(itemId: "u1") // removing twice is harmless
        #expect(try await repo.current().items == [second])
    }

    @Test("Pantry: changing a unit that does not exist throws itemNotFound")
    func pantryNotFound() async throws {
        let repo = repositories.pantry
        let ghost = unit("ghost", of: "milk")
        await #expect(throws: PantryError.itemNotFound(id: "ghost")) {
            try await repo.update(ghost)
        }
        await #expect(throws: PantryError.itemNotFound(id: "ghost")) {
            try await repo.moveToFreezer(itemId: "ghost")
        }
        await #expect(throws: PantryError.itemNotFound(id: "ghost")) {
            try await repo.moveToFridge(itemId: "ghost", expiresAt: nil)
        }
    }

    // MARK: - Meal history

    @Test("Meal history: record, latest selection per recipe and entries since a date")
    func mealHistory() async throws {
        let repo = repositories.mealHistory
        try await repo.record(recipeId: "toast", at: day)
        try await repo.record(recipeId: "toast", at: day.addingTimeInterval(2 * 86_400))
        try await repo.record(recipeId: "stew", at: day.addingTimeInterval(86_400))

        #expect(try await repo.lastSelection(forRecipeId: "toast") == day.addingTimeInterval(2 * 86_400))
        #expect(try await repo.lastSelection(forRecipeId: "unknown") == nil)

        let recent = try await repo.entries(since: day.addingTimeInterval(86_400))
        #expect(Set(recent.map(\.recipeId)) == ["toast", "stew"])
        #expect(recent.count == 2)
        #expect(Set(recent.map(\.id)).count == 2) // every entry gets its own id
    }

    // MARK: - Starter content

    @Test("A fresh install seeds the 50 ingredients and the 15 recipes into SwiftData, once")
    func seedsStarterContent() async throws {
        let onboarding = UserDefaultsOnboardingStateRepository(suiteName: "tests.\(UUID().uuidString)")
        let seedCatalog = SeedStarterCatalogUseCase(ingredientRepository: repositories.ingredients, onboardingState: onboarding)
        let seedRecipes = SeedStarterRecipesUseCase(recipeRepository: repositories.recipes,
                                                    ingredientRepository: repositories.ingredients, onboardingState: onboarding)

        #expect(try await seedCatalog.execute())
        #expect(try await seedRecipes.execute() == 15)
        #expect(try await repositories.ingredients.fetchAll().count == StarterCatalog.ingredients.count)
        #expect(Set(try await repositories.recipes.fetchAll().map(\.id)) == Set(StarterRecipes.recipes.map(\.id)))

        // The flags live in UserDefaults: a second launch loads nothing.
        #expect(try await seedCatalog.execute() == false)
        #expect(try await seedRecipes.execute() == 0)
        #expect(try await repositories.recipes.fetchAll().count == 15)
    }
}
#endif
