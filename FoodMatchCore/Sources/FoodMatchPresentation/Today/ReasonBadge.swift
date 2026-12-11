import Foundation
import FoodMatchDomain

/// A ranking reason ready to draw: text, SF Symbol and tone (ADR 0009).
/// Views only map the tone to a colour; the text doubles as the accessibility label,
/// so colour is never the only cue.
public struct ReasonBadge: Equatable, Hashable, Sendable, Identifiable {
    public enum Tone: Equatable, Hashable, Sendable {
        /// Use it today or lose it.
        case urgent
        /// Needs attention soon or an action (thaw).
        case warning
        /// Plain information, good news included: the symbol says it is good, colour is kept for what needs action
        /// (JERARQUIA-TEXTO.md).
        case neutral
    }

    public let text: String
    public let systemImage: String
    public let tone: Tone

    public var id: String { text }

    public init(text: String, systemImage: String, tone: Tone) {
        self.text = text
        self.systemImage = systemImage
        self.tone = tone
    }

    public init(_ reason: RankingReason) {
        switch reason {
        case let .expiresSoon(ingredient, daysLeft):
            let when = switch daysLeft {
            case ...0: "caduca hoy"
            case 1: "caduca mañana"
            default: "caduca en \(daysLeft) días"
            }
            self.init(text: "\(ingredient.name) \(when)", systemImage: "clock.badge.exclamationmark",
                      tone: daysLeft <= 1 ? .urgent : .warning)
        case let .usesPerishable(ingredient):
            self.init(text: "Gasta pronto: \(ingredient.name.lowercased())", systemImage: "leaf", tone: .warning)
        case let .needsThawing(ingredients):
            self.init(text: "Descongela \(Self.list(ingredients.map(\.name)))", systemImage: "snowflake", tone: .warning)
        case .allIngredientsAvailable:
            self.init(text: "Lo tienes todo", systemImage: "checkmark.circle", tone: .neutral)
        case let .missingIngredients(named, count):
            // Name them while the list stays short; beyond two, a count reads better on a card.
            let text = if named.count == count, count <= 2 {
                "\(count == 1 ? "Falta" : "Faltan"): \(Self.list(named.map(\.name)))"
            } else {
                count == 1 ? "Falta 1 ingrediente" : "Faltan \(count) ingredientes"
            }
            // Missing something is information, not urgency: orange stays for what expires this week.
            self.init(text: text, systemImage: "cart", tone: .neutral)
        case .notCookedRecently(nil):
            self.init(text: "Nunca la has hecho", systemImage: "sparkles", tone: .neutral)
        case let .notCookedRecently(daysAgo?):
            self.init(text: "Hace \(daysAgo) días que no la haces", systemImage: "calendar", tone: .neutral)
        case let .cookedRecently(daysAgo):
            let when = switch daysAgo {
            case ...0: "hoy"
            case 1: "ayer"
            default: "hace \(daysAgo) días"
            }
            self.init(text: "La hiciste \(when)", systemImage: "arrow.counterclockwise", tone: .neutral)
        case .freezerFriendlyDish:
            self.init(text: "Se puede congelar", systemImage: "archivebox", tone: .neutral)
        }
    }

    /// The first badges for a recipe, without repeating a text. The order comes from the domain.
    public static func badges(for result: RecipeRankingResult, limit: Int = 3) -> [ReasonBadge] {
        var seen = Set<String>()
        return result.reasons
            .map(ReasonBadge.init)
            .filter { seen.insert($0.text).inserted }
            .prefix(max(limit, 0))
            .map { $0 }
    }

    /// "nata", "nata y pollo", "nata, pollo y 2 más".
    private static func list(_ names: [String]) -> String {
        let lowered = names.map { $0.lowercased() }
        switch lowered.count {
        case 0: return ""
        case 1: return lowered[0]
        case 2: return "\(lowered[0]) y \(lowered[1])"
        default: return "\(lowered[0]), \(lowered[1]) y \(lowered.count - 2) más"
        }
    }
}
