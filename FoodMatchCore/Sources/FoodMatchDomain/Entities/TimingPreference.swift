import Foundation

public enum TimingPreference: String, Codable, Sendable {
    case now = "NOW"           // "Comer ahora": solo cuentan ingredientes activos (nevera)
    case tomorrow = "TOMORROW" // "Planificar mañana": los congelados también cuentan (hay tiempo de descongelar)
}
