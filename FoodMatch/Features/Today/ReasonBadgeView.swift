import SwiftUI
import FoodMatchPresentation

/// One ranking reason: icon + text, tinted by tone. Provisional styling until the Today design is final.
struct ReasonBadgeView: View {
    let badge: ReasonBadge

    var body: some View {
        Label(badge.text, systemImage: badge.systemImage)
            .font(.subheadline)
            .foregroundStyle(color)
    }

    private var color: Color {
        switch badge.tone {
        case .urgent: .red
        case .warning: .orange
        case .positive: .green
        case .neutral: .secondary
        }
    }
}
