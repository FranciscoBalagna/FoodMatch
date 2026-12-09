import Foundation

public struct UserFilters: Codable, Equatable, Sendable {
    /// Techo de esfuerzo aceptado hoy (1...5). Es un FILTRO, no solo una preferencia de ranking.
    public var lazinessLevel: Int
    public var timingPreference: TimingPreference
    /// Si es true, se ignora la disponibilidad de despensa y se prioriza variedad.
    public var cravingMode: Bool

    public init(lazinessLevel: Int, timingPreference: TimingPreference, cravingMode: Bool) {
        self.lazinessLevel = min(max(lazinessLevel, 1), 5)
        self.timingPreference = timingPreference
        self.cravingMode = cravingMode
    }
}
