import Foundation

/// Cierra el ciclo: cada vez que el usuario elige una receta, queda registrada para que
/// VarietyScorer pueda penalizar la repetición en próximas rankings.
struct RecordMealSelectionUseCase: Sendable {
    private let mealHistoryRepository: any MealHistoryRepository

    init(mealHistoryRepository: any MealHistoryRepository) {
        self.mealHistoryRepository = mealHistoryRepository
    }

    func execute(recipeId: String, at date: Date = .now) async throws {
        try await mealHistoryRepository.record(recipeId: recipeId, at: date)
    }
}
