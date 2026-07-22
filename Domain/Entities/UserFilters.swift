import Foundation

struct UserFilters: Codable, Equatable, Sendable {
    /// Techo de esfuerzo aceptado hoy (1...5). Es un FILTRO, no solo una preferencia de ranking.
    var lazinessLevel: Int
    var timingPreference: TimingPreference
    /// Si es true, se ignora la disponibilidad de despensa y se prioriza variedad.
    var cravingMode: Bool

    init(lazinessLevel: Int, timingPreference: TimingPreference, cravingMode: Bool) {
        self.lazinessLevel = min(max(lazinessLevel, 1), 5)
        self.timingPreference = timingPreference
        self.cravingMode = cravingMode
    }
}
