import SwiftUI
import FoodMatchPresentation

/// The chosen recipe: what it needs and what you have. Steps and photos come later.
struct RecipeDetailView: View {
    let card: RecipeCard

    var body: some View {
        List {
            Section {
                if let main = card.mainBadge {
                    ReasonBadgeView(badge: main)
                }
                Text(card.detailsLine)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            Section {
                ForEach(card.ingredients) { line in
                    Label {
                        Text(line.name)
                    } icon: {
                        Image(systemName: symbol(for: line.status))
                            .foregroundStyle(color(for: line.status))
                    }
                    .accessibilityValue(statusText(line.status))
                }
            } header: {
                Text("Ingredientes")
            } footer: {
                Text(card.pantrySummary)
            }

            if !card.otherBadges.isEmpty {
                Section("Por qué hoy") {
                    ForEach(card.otherBadges) { badge in
                        Label(badge.text, systemImage: badge.systemImage)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle(card.name)
    }

    private func symbol(for status: RecipeCard.IngredientStatus) -> String {
        switch status {
        case .atHome: "checkmark.circle.fill"
        case .toThaw: "snowflake"
        case .missing: "cart"
        }
    }

    private func color(for status: RecipeCard.IngredientStatus) -> Color {
        switch status {
        case .atHome: .secondary
        case .toThaw: .orange
        case .missing: .secondary
        }
    }

    private func statusText(_ status: RecipeCard.IngredientStatus) -> String {
        switch status {
        case .atHome: "En casa"
        case .toThaw: "Hay que descongelar"
        case .missing: "Falta"
        }
    }
}
