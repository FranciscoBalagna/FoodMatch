import Foundation

public enum IngredientError: Error, Equatable, Sendable {
    case emptyName
    case notFound(id: String)
}

/// Crea un ingrediente que no estaba en el catálogo, p. ej. desde la búsqueda al añadir a la despensa.
public struct CreateIngredientUseCase: Sendable {
    private let ingredientRepository: any IngredientRepository
    private let makeId: @Sendable () -> String

    public init(
        ingredientRepository: any IngredientRepository,
        makeId: @escaping @Sendable () -> String = { UUID().uuidString }
    ) {
        self.ingredientRepository = ingredientRepository
        self.makeId = makeId
    }

    /// Si ya existe un ingrediente con el mismo nombre (sin distinguir mayúsculas ni tildes), devuelve ese
    /// en lugar de crear un duplicado (y lo desarchiva si estaba archivado). Los ingredientes duraderos no guardan vida típica: no caducan pronto.
    @discardableResult
    public func execute(
        name: String,
        category: String,
        expirationType: ExpirationType,
        isFreezerFriendly: Bool,
        defaultShelfLifeDays: Int?
    ) async throws -> Ingredient {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { throw IngredientError.emptyName }

        let existing = try await ingredientRepository.fetchAll()
        if let match = existing.first(where: {
            $0.name.compare(trimmedName, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
        }) {
            // Recreating an archived ingredient brings it back instead of making a duplicate (ADR 0010).
            guard match.isArchived else { return match }
            let restored = match.withArchived(false)
            try await ingredientRepository.upsert(restored)
            return restored
        }

        let ingredient = Ingredient(
            id: makeId(),
            name: trimmedName,
            category: category,
            expirationType: expirationType,
            isFreezerFriendly: isFreezerFriendly,
            defaultShelfLifeDays: expirationType == .durable ? nil : defaultShelfLifeDays
        )
        try await ingredientRepository.upsert(ingredient)
        return ingredient
    }
}
