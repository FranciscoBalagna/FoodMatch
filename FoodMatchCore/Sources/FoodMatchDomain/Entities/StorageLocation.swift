import Foundation

/// Dónde está guardada una unidad de la despensa. Solo la nevera genera urgencia: lo congelado está a salvo.
public enum StorageLocation: String, Codable, CaseIterable, Sendable {
    case fridge = "FRIDGE"
    case freezer = "FREEZER"
}
