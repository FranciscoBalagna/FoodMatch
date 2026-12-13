import Foundation
import FoodMatchDomain

/// Fecha fija para que ningún test dependa del reloj real.
public let referenceDate = Date(timeIntervalSince1970: 1_765_000_000)

/// Calendario fijo (gregoriano, UTC) para que contar días no dependa de la zona horaria de la máquina.
public let testCalendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC")!
    return calendar
}()

public func daysAgo(_ days: Double) -> Date {
    referenceDate.addingTimeInterval(-days * 86_400)
}

public func inDays(_ days: Int) -> Date {
    testCalendar.date(byAdding: .day, value: days, to: referenceDate)!
}

public enum Fixtures {
    public static let spinach = Ingredient(id: "spinach", name: "Spinach", category: "vegetables", expirationType: .high, isFreezerFriendly: false)
    public static let chicken = Ingredient(id: "chicken", name: "Chicken", category: "meat", expirationType: .high, isFreezerFriendly: true)
    public static let pasta = Ingredient(id: "pasta", name: "Pasta", category: "dry", expirationType: .durable, isFreezerFriendly: false)
    public static let tomatoSauce = Ingredient(id: "tomato-sauce", name: "Tomato sauce", category: "canned", expirationType: .durable, isFreezerFriendly: false)
    public static let rice = Ingredient(id: "rice", name: "Rice", category: "dry", expirationType: .durable, isFreezerFriendly: false)
    public static let eggs = Ingredient(id: "eggs", name: "Eggs", category: "dairy", expirationType: .high, isFreezerFriendly: false)

    public static let allIngredients = [spinach, chicken, pasta, tomatoSauce, rice, eggs]

    public static func recipe(_ id: String, _ ingredientIds: [String], laziness: Int = 1, freezer: Bool = false) -> Recipe {
        Recipe(id: id, name: id, ingredientIds: ingredientIds, category: "main", lazinessLevel: laziness, isFreezerFriendly: freezer)
    }

    public static func item(_ ingredientId: String, _ location: StorageLocation = .fridge, expiresIn days: Int? = nil,
                     id: String? = nil) -> PantryItem {
        PantryItem(id: id ?? "\(ingredientId)-\(location.rawValue)-\(days.map(String.init) ?? "none")",
                   ingredientId: ingredientId, location: location, addedAt: daysAgo(1),
                   expiresAt: days.map(inDays))
    }

    /// Despensa sin fechas: el ranking usa la volatilidad de cada ingrediente.
    public static func pantry(active: [String] = [], frozen: [String] = []) -> PantryState {
        PantryState(items: active.map { item($0, .fridge) } + frozen.map { item($0, .freezer) })
    }

    public static func useCase(
        recipes: [Recipe],
        pantry: PantryState,
        history: [MealHistoryEntry] = [],
        ingredients: [Ingredient] = allIngredients
    ) -> RankRecipesUseCase {
        RankRecipesUseCase(
            recipeRepository: InMemoryRecipeRepository(recipes: recipes),
            ingredientRepository: InMemoryIngredientRepository(ingredients: ingredients),
            pantryRepository: InMemoryPantryRepository(state: pantry),
            mealHistoryRepository: InMemoryMealHistoryRepository(entries: history),
            now: { referenceDate },
            calendar: testCalendar
        )
    }

    public static func filters(laziness: Int = 5, timing: TimingPreference = .now, craving: Bool = false) -> UserFilters {
        UserFilters(lazinessLevel: laziness, timingPreference: timing, cravingMode: craving)
    }
}
