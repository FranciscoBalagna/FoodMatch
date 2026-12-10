import SwiftUI
import FoodMatchDomain
import FoodMatchPresentation

/// "Pantry" tab: fridge and freezer, with the most urgent items on top (FLUJO-DESPENSA.md).
struct PantryScreen: View {
    @Bindable var viewModel: PantryViewModel
    @Environment(\.dependencies) private var dependencies

    var body: some View {
        NavigationStack(path: $viewModel.path) {
            content
                .navigationTitle("Despensa")
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Añadir", systemImage: "plus") { viewModel.showAdd() }
                    }
                }
                .navigationDestination(for: PantryRoute.self) { route in
                    switch route {
                    case let .itemDetail(itemId):
                        PantryItemDetailView(viewModel: viewModel, itemId: itemId)
                    }
                }
        }
        .task { await viewModel.load() }
        .sheet(item: $viewModel.sheet, onDismiss: { Task { await viewModel.load() } }) { sheet in
            switch sheet {
            case .add:
                if let dependencies {
                    AddPantryItemSheet(viewModel: dependencies.makeAddPantryItemViewModel())
                }
            case let .detail(itemId):
                NavigationStack {
                    PantryItemDetailView(viewModel: viewModel, itemId: itemId)
                }
            case let .thaw(itemId):
                ThawSheet(viewModel: viewModel, itemId: itemId)
                    .presentationDetents([.medium])
            }
        }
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
            if viewModel.isPantryEmpty {
                ContentUnavailableView {
                    Label("Tu nevera está vacía", systemImage: "refrigerator")
                } description: {
                    Text("Añade lo que tienes en casa y te diré qué cocinar con ello.")
                } actions: {
                    Button("Añadir alimentos") { viewModel.showAdd() }
                        .buttonStyle(.borderedProminent)
                }
            } else {
                list
            }
        }
    }

    private var list: some View {
        List {
            Section {
                Picker("Ubicación", selection: $viewModel.location) {
                    Text("Nevera (\(viewModel.fridgeCount))").tag(StorageLocation.fridge)
                    Text("Congelador (\(viewModel.freezerCount))").tag(StorageLocation.freezer)
                }
                .pickerStyle(.segmented)
                .listRowBackground(Color.clear)
                .listRowInsets(EdgeInsets())
            }

            switch viewModel.location {
            case .fridge:
                fridgeSections
            case .freezer:
                freezerSection
            }
        }
    }

    @ViewBuilder
    private var fridgeSections: some View {
        if viewModel.fridgeSections.isEmpty {
            emptySection(title: "Nada en la nevera", systemImage: "refrigerator",
                         text: "Añade lo que tengas con el botón +.")
        } else {
            if viewModel.isEverythingInFridgeExpired {
                Section {
                    Label("Nada de esto cuenta para las recetas.", systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.red)
                }
            }
            ForEach(viewModel.fridgeSections) { section in
                Section {
                    ForEach(section.rows) { row in
                        PantryRowView(row: row, tone: section.section.tone)
                            .pantryRowActions(row: row, viewModel: viewModel)
                    }
                } header: {
                    PantrySectionHeader(section: section.section)
                } footer: {
                    if let footer = section.section.footer { Text(footer) }
                }
            }
        }
    }

    @ViewBuilder
    private var freezerSection: some View {
        if viewModel.freezerRows.isEmpty {
            emptySection(title: "Nada en el congelador", systemImage: "snowflake",
                         text: "Congela lo que no vayas a usar a tiempo deslizando a la derecha en la nevera.")
        } else {
            Section {
                ForEach(viewModel.freezerRows) { row in
                    PantryRowView(row: row, tone: .neutral)
                        .pantryRowActions(row: row, viewModel: viewModel)
                }
            }
        }
    }

    private func emptySection(title: String, systemImage: String, text: String) -> some View {
        Section {
            ContentUnavailableView(title, systemImage: systemImage, description: Text(text))
                .listRowBackground(Color.clear)
        }
    }
}

#Preview {
    PantryScreen(viewModel: AppDependencies.preview().makePantryViewModel())
}
