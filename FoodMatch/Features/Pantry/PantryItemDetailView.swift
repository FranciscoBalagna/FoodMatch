import SwiftUI
import FoodMatchDomain
import FoodMatchPresentation

/// Detail of one unit: where it is, its expiration date (fridge only), when it was added, and removing it.
struct PantryItemDetailView: View {
    let viewModel: PantryViewModel
    let itemId: String
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Group {
            if let detail = viewModel.detail(for: itemId) {
                form(for: detail)
            } else {
                ContentUnavailableView("Ya no está en la despensa", systemImage: "questionmark.circle")
            }
        }
        .navigationTitle(viewModel.detail(for: itemId)?.ingredient.name ?? "")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Hecho") { dismiss() }
            }
        }
    }

    private func form(for detail: PantryItemDetail) -> some View {
        Form {
            Section {
                LabeledContent("Categoría", value: detail.ingredient.category)
                LabeledContent("Dónde", value: detail.item.location == .fridge ? "Nevera" : "Congelador")
                LabeledContent("Añadido el", value: viewModel.formatter.shortDate(detail.item.addedAt))
            }

            if detail.item.location == .fridge {
                Section("Caducidad") {
                    Toggle("Sin fecha", isOn: noDateBinding(for: detail))
                    if let expiresAt = detail.item.expiresAt {
                        DatePicker(
                            "Caduca el",
                            selection: Binding(
                                get: { expiresAt },
                                set: { newValue in Task { await viewModel.updateExpiration(itemId: itemId, expiresAt: newValue) } }
                            ),
                            in: viewModel.expirationDateRange,
                            displayedComponents: .date
                        )
                        .datePickerStyle(.graphical)
                    }
                }
            }

            Section {
                if detail.item.location == .fridge && detail.ingredient.isFreezerFriendly {
                    Button("Congelar", systemImage: "snowflake") {
                        Task { await viewModel.freeze(itemId: itemId) }
                    }
                }
                if detail.item.location == .freezer {
                    Button("Descongelar…", systemImage: "drop") { viewModel.showThaw(itemId: itemId) }
                }
                Button("Quitar de la despensa", systemImage: "trash", role: .destructive) {
                    Task { await viewModel.remove(itemId: itemId) }
                }
            }
        }
    }

    /// Turning "Sin fecha" off proposes the estimated date from today.
    private func noDateBinding(for detail: PantryItemDetail) -> Binding<Bool> {
        Binding(
            get: { detail.item.expiresAt == nil },
            set: { noDate in
                let newDate: Date? = noDate ? nil : (viewModel.suggestedThawExpiration(for: itemId) ?? viewModel.expirationDateRange.lowerBound)
                Task { await viewModel.updateExpiration(itemId: itemId, expiresAt: newDate) }
            }
        )
    }
}
