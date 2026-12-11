import SwiftUI
import FoodMatchDomain
import FoodMatchPresentation

/// Placeholder for the "Today" tab: the ranking in three groups (ready, missing some, incomplete)
/// until the swipe deck exists.
struct TodayScreen: View {
    @Bindable var viewModel: TodayViewModel

    var body: some View {
        NavigationStack(path: $viewModel.path) {
            content
                .navigationTitle("Hoy")
                .navigationDestination(for: TodayRoute.self) { route in
                    switch route {
                    case let .recipeDetail(recipeId):
                        Text(recipeId) // Recipe detail comes in a later step.
                    }
                }
        }
        .task { await viewModel.load() }
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle, .loading:
            ProgressView()
        case let .failed(message):
            ContentUnavailableView("Algo ha fallado", systemImage: "exclamationmark.triangle", description: Text(message))
        case .loaded:
            if viewModel.visibleRecipes.isEmpty {
                ContentUnavailableView(
                    "Todavía no hay recetas",
                    systemImage: "fork.knife",
                    description: Text("Pronto podrás añadir las tuyas.")
                )
            } else {
                List {
                    if viewModel.showsEmptyPantryHint {
                        Text("Añade lo que tienes en la Despensa para ver primero lo que puedes cocinar ya.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .listRowBackground(Color.clear)
                    }
                    if let sections = viewModel.sections {
                        ForEach(sections) { group in
                            Section(group.section.title) {
                                rows(for: group.recipes)
                            }
                        }
                    } else {
                        rows(for: viewModel.visibleRecipes)
                    }
                }
                .refreshable { await viewModel.load() }
            }
        }
    }

    private func rows(for recipes: [RecipeRankingResult]) -> some View {
        ForEach(recipes) { result in
            RecipeRow(name: result.recipe.name, badges: viewModel.badges(for: result))
        }
    }
}

/// Name first, then the main reason with its tone, then the rest in one quiet line (JERARQUIA-TEXTO.md).
private struct RecipeRow: View {
    let name: String
    let badges: [ReasonBadge]

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(name)
                .font(.headline)
            if let main = badges.first {
                ReasonBadgeView(badge: main)
            }
            if badges.count > 1 {
                Text(badges.dropFirst().map(\.text).joined(separator: " · "))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}
