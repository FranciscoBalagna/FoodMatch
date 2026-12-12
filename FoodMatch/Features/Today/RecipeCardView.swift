import SwiftUI
import FoodMatchPresentation

/// One recipe card of the Today deck. Reads top to bottom: name, main reason, details, ingredients,
/// other reasons. Reasons about availability are left out: the ingredient groups already say it (JERARQUIA-TEXTO.md, ADR 0012). No fake photos: a soft header with a symbol until there are images.
struct RecipeCardView: View {
    let card: RecipeCard

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header

            VStack(alignment: .leading, spacing: 6) {
                Text(card.name)
                    .font(.title2)
                    .bold()
                    .lineLimit(2)
                if let main = card.cardMainBadge {
                    ReasonBadgeView(badge: main)
                }
                Text(card.detailsLine)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            VStack(alignment: .leading, spacing: 6) {
                if let atHome = card.atHomeSummary {
                    ingredientGroup("Tienes", atHome, systemImage: "checkmark.circle", color: .secondary)
                }
                if let toThaw = card.toThawSummary {
                    ingredientGroup("Descongela", toThaw, systemImage: "snowflake", color: .orange)
                }
                if let missing = card.missingSummary {
                    ingredientGroup("Te falta", missing, systemImage: "cart", color: .secondary)
                }
            }

            if !card.cardOtherBadges.isEmpty {
                Text(card.cardOtherBadges.map(\.text).joined(separator: " · "))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.background, in: RoundedRectangle(cornerRadius: 24))
        .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(.quaternary))
        .shadow(color: .black.opacity(0.08), radius: 12, y: 4)
    }

    private var header: some View {
        RoundedRectangle(cornerRadius: 16)
            .fill(Color.accentColor.opacity(0.12))
            .frame(height: 110)
            .overlay {
                Image(systemName: "fork.knife")
                    .font(.system(size: 44))
                    .foregroundStyle(Color.accentColor.opacity(0.6))
            }
            .accessibilityHidden(true)
    }

    private func ingredientGroup(_ title: String, _ names: String, systemImage: String, color: Color) -> some View {
        Label {
            Text("\(Text(title).fontWeight(.medium)): \(names)")
        } icon: {
            Image(systemName: systemImage)
        }
        .font(.subheadline)
        .foregroundStyle(color)
    }
}
