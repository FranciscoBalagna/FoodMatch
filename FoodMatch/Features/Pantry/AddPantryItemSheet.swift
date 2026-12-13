import SwiftUI
import FoodMatchDomain
import FoodMatchPresentation

/// Searchable catalogue. The "+" on each row adds it in one tap with the estimated date; tapping the name
/// opens the full form; when nothing matches, the last row creates the ingredient.
struct AddPantryItemSheet: View {
    @State var viewModel: AddPantryItemViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var path: [AddPantryStep] = []

    var body: some View {
        NavigationStack(path: $path) {
            list
                .navigationTitle("Añadir a la despensa")
                .navigationBarTitleDisplayMode(.inline)
                .searchable(text: $viewModel.searchText, prompt: "Buscar ingrediente")
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Hecho") { dismiss() }
                    }
                }
                .navigationDestination(for: AddPantryStep.self) { step in
                    switch step {
                    case let .form(ingredient):
                        AddPantryItemForm(viewModel: viewModel, ingredient: ingredient) { path.removeAll() }
                    case let .create(draft):
                        CreateIngredientForm(viewModel: viewModel, draft: draft) { created in
                            path = [.form(created)]
                        }
                    }
                }
        }
        .task { await viewModel.load() }
        .sensoryFeedback(.success, trigger: viewModel.confirmations)
    }

    @ViewBuilder
    private var list: some View {
        switch viewModel.catalogue {
        case .idle, .loading:
            ProgressView()
        case let .failed(message):
            ContentUnavailableView("Algo ha fallado", systemImage: "exclamationmark.triangle", description: Text(message))
        case .loaded:
            List {
                ForEach(viewModel.groups) { group in
                    Section(group.category) {
                        ForEach(group.ingredients) { ingredient in
                            row(for: ingredient)
                        }
                    }
                }
                if viewModel.canCreateFromSearch {
                    Section {
                        NavigationLink(value: AddPantryStep.create(viewModel.makeDraftFromSearch())) {
                            Label("Crear «\(viewModel.makeDraftFromSearch().name)»", systemImage: "plus.circle")
                        }
                    }
                }
            }
            .overlay {
                if viewModel.groups.isEmpty && !viewModel.canCreateFromSearch {
                    if viewModel.searchText.isEmpty {
                        ContentUnavailableView("El catálogo está vacío", systemImage: "list.bullet",
                                               description: Text("Busca un ingrediente para crearlo."))
                    } else {
                        ContentUnavailableView.search
                    }
                }
            }
            .alert(
                "Algo ha fallado",
                isPresented: Binding(get: { viewModel.actionError != nil }, set: { if !$0 { viewModel.dismissActionError() } }),
                actions: { Button("Aceptar", role: .cancel) {} },
                message: { Text(viewModel.actionError ?? "") }
            )
        }
    }

    private func row(for ingredient: Ingredient) -> some View {
        HStack {
            NavigationLink(value: AddPantryStep.form(ingredient)) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(ingredient.name)
                    if let confirmation = viewModel.confirmations[ingredient.id] {
                        Text(confirmation)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .transition(.opacity)
                    }
                }
            }
            Button {
                Task {
                    if await viewModel.quickAdd(ingredient) {
                        try? await Task.sleep(for: .seconds(3))
                        withAnimation { viewModel.clearConfirmation(for: ingredient.id) }
                    }
                }
            } label: {
                Image(systemName: "plus.circle.fill")
                    .imageScale(.large)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .buttonStyle(.borderless)
            .accessibilityLabel("Añadir \(ingredient.name) a la nevera")
        }
    }
}

enum AddPantryStep: Hashable {
    case form(Ingredient)
    case create(NewIngredientDraft)
}

/// Full form: where, and the expiration date (estimated by default, or none).
struct AddPantryItemForm: View {
    let viewModel: AddPantryItemViewModel
    let ingredient: Ingredient
    let onAdded: () -> Void

    @State private var location: StorageLocation = .fridge
    /// Placeholder until `onAppear` sets the estimated date: views never read the clock.
    @State private var expiresAt = Date.distantPast
    @State private var withoutDate = false
    @State private var showsPicker = false

    var body: some View {
        Form {
            if ingredient.isFreezerFriendly {
                Picker("Dónde", selection: $location) {
                    Text("Nevera").tag(StorageLocation.fridge)
                    Text("Congelador").tag(StorageLocation.freezer)
                }
                .pickerStyle(.segmented)
            }

            if location == .fridge {
                Section("Caducidad") {
                    Toggle("Sin fecha", isOn: $withoutDate)
                    if !withoutDate {
                        Button {
                            withAnimation { showsPicker.toggle() }
                        } label: {
                            LabeledContent("Caduca el", value: dateLabel)
                        }
                        .foregroundStyle(.primary)
                        if showsPicker {
                            DatePicker("Caduca el", selection: $expiresAt, in: viewModel.expirationDateRange, displayedComponents: .date)
                                .datePickerStyle(.graphical)
                        }
                    }
                }
            }

            Section {
                Button("Añadir") {
                    Task {
                        if await viewModel.add(ingredient: ingredient, location: location, expiresAt: expiresAt, withoutDate: withoutDate) {
                            onAdded()
                        }
                    }
                }
                .frame(maxWidth: .infinity)
                .bold()
            }
        }
        .navigationTitle(ingredient.name)
        .onAppear {
            if let estimated = viewModel.estimatedExpiration(for: ingredient) {
                expiresAt = estimated
            } else {
                withoutDate = true
                expiresAt = viewModel.expirationDateRange.lowerBound
            }
        }
    }

    private var dateLabel: String {
        if viewModel.isEstimatedDate(expiresAt, for: ingredient) {
            return viewModel.estimatedExpirationLabel(for: ingredient)
        }
        return viewModel.formatter.shortDate(expiresAt)
    }
}

/// Creates an ingredient that is not in the catalogue and comes back to the form with it selected.
struct CreateIngredientForm: View {
    let viewModel: AddPantryItemViewModel
    @State var draft: NewIngredientDraft
    let onCreated: (Ingredient) -> Void

    var body: some View {
        Form {
            TextField("Nombre", text: $draft.name)
            Picker("Categoría", selection: $draft.category) {
                ForEach(NewIngredientDraft.categories, id: \.self) { Text($0).tag($0) }
            }
            Picker("Tipo", selection: $draft.expirationType) {
                Text("Fresco").tag(ExpirationType.high)
                Text("Larga duración").tag(ExpirationType.durable)
            }
            .pickerStyle(.segmented)
            Toggle("Se puede congelar", isOn: $draft.isFreezerFriendly)
            if draft.expirationType == .high {
                Stepper("Dura en nevera: \(draft.shelfLifeDays) \(draft.shelfLifeDays == 1 ? "día" : "días")",
                        value: $draft.shelfLifeDays, in: 1...60)
            }
        }
        .navigationTitle("Nuevo ingrediente")
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Guardar") {
                    Task {
                        if let created = await viewModel.createIngredient(draft) {
                            onCreated(created)
                        }
                    }
                }
                .disabled(!draft.canSave)
            }
        }
    }
}
