import SwiftUI
import FoodMatchPresentation

/// Placeholder for the "Pantry" tab, replaced by the pantry feature (PantryViewModel and its views).
struct PantryScreen: View {
    @State private var path: [PantryRoute] = []

    var body: some View {
        NavigationStack(path: $path) {
            ContentUnavailableView("Despensa", systemImage: "refrigerator", description: Text("Próximamente."))
                .navigationTitle("Despensa")
        }
    }
}
