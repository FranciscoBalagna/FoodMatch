import SwiftUI
import FoodMatchPresentation

/// The main ranking reason of a recipe: icon + text, tinted only when it asks for action (JERARQUIA-TEXTO.md).
struct ReasonBadgeView: View {
    let badge: ReasonBadge

    var body: some View {
        Label(badge.text, systemImage: badge.systemImage)
            .font(.subheadline)
            .fontWeight(.medium)
            .monospacedDigit()
            .foregroundStyle(color)
    }

    private var color: Color {
        switch badge.tone {
        case .urgent: .red
        case .warning: .orange
        case .neutral: .secondary
        }
    }
}
