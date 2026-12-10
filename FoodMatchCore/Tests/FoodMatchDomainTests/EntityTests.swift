import Foundation
import Testing
@testable import FoodMatchDomain
import FoodMatchTestSupport

@Suite("Domain entities")
struct EntityTests {
    @Test("Effort levels are clamped to 1...5", arguments: [(-3, 1), (0, 1), (3, 3), (5, 5), (9, 5)])
    func effortIsClamped(input: Int, expected: Int) {
        #expect(Fixtures.recipe("r", ["rice"], laziness: input).lazinessLevel == expected)
        #expect(UserFilters(lazinessLevel: input, timingPreference: .now, cravingMode: false).lazinessLevel == expected)
    }

    @Test("Recording a meal stores it in the history")
    func recordMealSelection() async throws {
        let history = InMemoryMealHistoryRepository()
        let sut = RecordMealSelectionUseCase(mealHistoryRepository: history)

        try await sut.execute(recipeId: "pasta-sauce", at: referenceDate)

        #expect(try await history.lastSelection(forRecipeId: "pasta-sauce") == referenceDate)
    }
}
