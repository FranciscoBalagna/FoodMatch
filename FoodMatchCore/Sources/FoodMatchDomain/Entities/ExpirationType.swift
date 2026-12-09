import Foundation

/// Clasifica la volatilidad de un ingrediente para el motor de urgencia.
/// `high`: fresco/perecedero (verduras, lácteos, carne fresca) con riesgo real de desperdicio.
/// `durable`: larga duración (conservas, pasta, legumbres) sin presión temporal.
public enum ExpirationType: String, Codable, CaseIterable, Sendable {
    case high = "HIGH"
    case durable = "DURABLE"
}
