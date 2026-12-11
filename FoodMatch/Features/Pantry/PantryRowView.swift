import SwiftUI
import FoodMatchPresentation

/// One pantry unit: name, category and its expiration label. Read by VoiceOver as a single element.
struct PantryRowView: View {
    let row: PantryRow
    let tone: PantrySection.Tone
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 4))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))

        layout {
            VStack(alignment: .leading, spacing: 2) {
                Text(row.title)
                Text(row.subtitle)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            if !dynamicTypeSize.isAccessibilitySize { Spacer() }
            Text(row.expirationLabel)
                .font(.subheadline)
                .fontWeight(.medium)
                .monospacedDigit()
                .foregroundStyle(tone.color)
        }
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(row.accessibilityLabel)
    }
}

struct PantrySectionHeader: View {
    let section: PantrySection

    var body: some View {
        if let systemImage = section.systemImage {
            Label(section.title, systemImage: systemImage)
                .foregroundStyle(section.tone.color)
        } else {
            Text(section.title)
        }
    }
}

extension PantrySection.Tone {
    var color: Color {
        switch self {
        case .critical: .red
        case .warning: .orange
        case .neutral: .secondary
        }
    }
}

extension View {
    /// Swipe actions, context menu and accessibility actions for a row. Swiping is never the only way
    /// to do something (FLUJO-DESPENSA.md, accesibilidad).
    func pantryRowActions(row: PantryRow, viewModel: PantryViewModel) -> some View {
        modifier(PantryRowActions(row: row, viewModel: viewModel))
    }
}

private struct PantryRowActions: ViewModifier {
    let row: PantryRow
    let viewModel: PantryViewModel

    func body(content: Content) -> some View {
        Button { viewModel.showDetail(itemId: row.id) } label: { content }
            .buttonStyle(.plain)
            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                Button("Quitar", systemImage: "trash", role: .destructive) { remove() }
            }
            .swipeActions(edge: .leading) {
                if row.canFreeze {
                    Button("Congelar", systemImage: "snowflake") { freeze() }
                        .tint(.blue)
                } else if row.location == .freezer {
                    Button("Descongelar", systemImage: "drop") { viewModel.showThaw(itemId: row.id) }
                        .tint(.teal)
                }
            }
            .contextMenu {
                if row.canFreeze {
                    Button("Congelar", systemImage: "snowflake") { freeze() }
                }
                if row.location == .freezer {
                    Button("Descongelar", systemImage: "drop") { viewModel.showThaw(itemId: row.id) }
                }
                Button("Quitar", systemImage: "trash", role: .destructive) { remove() }
            }
            .accessibilityAction(named: "Quitar") { remove() }
            .accessibilityActions {
                if row.canFreeze {
                    Button("Congelar") { freeze() }
                }
                if row.location == .freezer {
                    Button("Descongelar") { viewModel.showThaw(itemId: row.id) }
                }
            }
    }

    private func remove() { Task { await viewModel.remove(itemId: row.id) } }
    private func freeze() { Task { await viewModel.freeze(itemId: row.id) } }
}
