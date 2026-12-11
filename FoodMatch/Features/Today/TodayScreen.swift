import SwiftUI
import FoodMatchDomain
import FoodMatchPresentation

/// Placeholder for the "Today" tab: a plain list of the ranking until the swipe deck exists.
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
                    description: Text("Cuando añadas recetas, aquí verás cuáles te convienen hoy.")
                )
            } else {
                List(viewModel.visibleRecipes) { result in
                    VStack(alignment: .leading, spacing: 6) {
                        Text(result.recipe.name)
                            .font(.headline)
                        ForEach(viewModel.badges(for: result)) { badge in
                            ReasonBadgeView(badge: badge)
                        }
                    }
                    .accessibilityElement(children: .combine)
                }
                .refreshable { await viewModel.load() }
            }
        }
    }
}
