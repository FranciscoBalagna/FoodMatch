import SwiftUI
import FoodMatchPresentation

/// "¿Hasta cuándo dura descongelado?": proposes today plus the typical shelf life, never the package date.
struct ThawSheet: View {
    let viewModel: PantryViewModel
    let itemId: String
    @Environment(\.dismiss) private var dismiss
    /// Placeholder until `onAppear` sets the suggested date: views never read the clock.
    @State private var expiresAt = Date.distantPast
    @State private var withoutDate = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("Sin fecha", isOn: $withoutDate)
                    if !withoutDate {
                        DatePicker("Caduca el", selection: $expiresAt, in: viewModel.expirationDateRange, displayedComponents: .date)
                    }
                } header: {
                    Text("¿Hasta cuándo dura descongelado?")
                } footer: {
                    Text("La fecha del envase ya no vale una vez descongelado.")
                        .font(.footnote)
                }
            }
            .navigationTitle(viewModel.detail(for: itemId).map { "Descongelar \($0.ingredient.name.lowercased())" } ?? "Descongelar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Descongelar") {
                        Task { await viewModel.thaw(itemId: itemId, expiresAt: withoutDate ? nil : expiresAt) }
                    }
                }
            }
            .onAppear {
                if let suggested = viewModel.suggestedThawExpiration(for: itemId) {
                    expiresAt = suggested
                } else {
                    withoutDate = true
                    expiresAt = viewModel.expirationDateRange.lowerBound
                }
            }
        }
    }
}
