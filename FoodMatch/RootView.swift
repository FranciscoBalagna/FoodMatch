import SwiftUI
import FoodMatchPresentation

/// Two tabs, each with its own navigation stack (ADR 0008).
struct RootView: View {
    private let dependencies: AppDependencies
    @State private var selectedTab: AppTab = .today
    @State private var todayViewModel: TodayViewModel

    init(dependencies: AppDependencies) {
        self.dependencies = dependencies
        _todayViewModel = State(initialValue: dependencies.makeTodayViewModel())
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            TodayScreen(viewModel: todayViewModel)
                .tabItem { Label("Hoy", systemImage: "fork.knife") }
                .tag(AppTab.today)

            PantryScreen()
                .tabItem { Label("Despensa", systemImage: "refrigerator") }
                .tag(AppTab.pantry)
        }
        .environment(\.dependencies, dependencies)
    }
}

#Preview {
    RootView(dependencies: .preview())
}
