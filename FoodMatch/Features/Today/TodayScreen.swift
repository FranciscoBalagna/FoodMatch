import SwiftUI
import FoodMatchDomain
import FoodMatchPresentation

/// "Today" tab: one recipe card at a time to swipe (default), or the whole ranking as a grouped list (ADR 0012).
struct TodayScreen: View {
    @Bindable var viewModel: TodayViewModel

    var body: some View {
        NavigationStack(path: $viewModel.path) {
            content
                .navigationTitle("Hoy")
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Picker("Vista", selection: $viewModel.displayMode) {
                            Label("Cartas", systemImage: "rectangle.stack").tag(TodayDisplayMode.cards)
                            Label("Lista", systemImage: "list.bullet").tag(TodayDisplayMode.list)
                        }
                        .pickerStyle(.segmented)
                        .labelStyle(.iconOnly)
                    }
                }
                .navigationDestination(for: TodayRoute.self) { route in
                    switch route {
                    case let .recipeDetail(recipeId):
                        if let card = viewModel.card(recipeId: recipeId) {
                            RecipeDetailView(card: card)
                        } else {
                            ContentUnavailableView("Esta receta ya no está", systemImage: "questionmark.circle")
                        }
                    }
                }
        }
        .task { await viewModel.load() }
        .alert(
            "Algo ha fallado",
            isPresented: Binding(get: { viewModel.actionError != nil }, set: { if !$0 { viewModel.dismissActionError() } }),
            actions: { Button("Aceptar", role: .cancel) {} },
            message: { Text(viewModel.actionError ?? "") }
        )
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case .idle, .loading:
            ProgressView()
        case let .failed(message):
            ContentUnavailableView("Algo ha fallado", systemImage: "exclamationmark.triangle", description: Text(message))
        case .loaded:
            if viewModel.allRecipes.isEmpty {
                ContentUnavailableView(
                    "Todavía no hay recetas",
                    systemImage: "fork.knife",
                    description: Text("Pronto podrás añadir las tuyas.")
                )
            } else {
                switch viewModel.displayMode {
                case .cards:
                    RecipeDeckView(viewModel: viewModel)
                case .list:
                    list
                }
            }
        }
    }

    private var list: some View {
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
                rows(for: viewModel.allRecipes)
            }
        }
        .refreshable { await viewModel.load() }
    }

    private func rows(for recipes: [RecipeRankingResult]) -> some View {
        ForEach(recipes) { result in
            Button {
                Task { await viewModel.choose(recipeId: result.id) }
            } label: {
                RecipeRow(name: result.recipe.name, badges: viewModel.badges(for: result))
            }
            .buttonStyle(.plain)
            .accessibilityHint("Elige esta receta y ábrela.")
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
