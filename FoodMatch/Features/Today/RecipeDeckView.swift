import SwiftUI
import FoodMatchPresentation

/// The Today deck: drag the top card left for «Hoy no» or right for «¡Esta!» (ADR 0012).
/// Swiping is never the only way: the buttons below and the VoiceOver actions do the same.
struct RecipeDeckView: View {
    @Bindable var viewModel: TodayViewModel
    @State private var offset: CGSize = .zero
    @State private var isPastThreshold = false
    /// From the tap on «¡Esta!» until the choice is saved or fails: blocks a second choice meanwhile.
    @State private var isChoosing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// How far the card has to travel to count as a swipe.
    private let threshold: CGFloat = 110

    var body: some View {
        VStack(spacing: 16) {
            if viewModel.showsEmptyPantryHint {
                Text("Añade lo que tienes en la Despensa para ver primero lo que puedes cocinar ya.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if let card = viewModel.currentCard {
                stack(top: card)
                if let position = viewModel.deckPosition {
                    Text(position)
                        .font(.footnote)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                buttons(for: card)
            } else if viewModel.isDeckFinished {
                finished
            }
        }
        .padding()
        .sensoryFeedback(.selection, trigger: isPastThreshold) { _, new in new }
    }

    private func stack(top card: RecipeCard) -> some View {
        ZStack {
            RecipeCardView(card: card)
                .overlay(alignment: .top) { stamp }
                .offset(x: offset.width, y: reduceMotion ? 0 : offset.height * 0.2)
                .rotationEffect(reduceMotion ? .zero : .degrees(Double(offset.width / 20)))
                .gesture(drag(for: card))
                .allowsHitTesting(!isChoosing)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(card.accessibilityLabel)
                .accessibilityHint("Desliza a la derecha para elegirla o a la izquierda para pasar.")
                .accessibilityActions {
                    Button("Elegir") { choose(card) }
                    Button("Hoy no") { skip(card) }
                    if viewModel.canUndo {
                        Button("Deshacer") { undo() }
                    }
                }
                .id(card.id)
        }
        // Blank cards peek out behind, so it reads as a deck without showing their text.
        // As a background they take the top card's size; the offset of a drag does not change it.
        .background { peekingCards(count: viewModel.upcomingCards().count) }
        .padding(.bottom, CGFloat(viewModel.upcomingCards().count) * 12 + 8)
    }

    private func peekingCards(count: Int) -> some View {
        ZStack {
            ForEach((1...max(count, 1)).reversed(), id: \.self) { depth in
                RoundedRectangle(cornerRadius: 24)
                    .fill(.background)
                    .overlay(RoundedRectangle(cornerRadius: 24).strokeBorder(.quaternary))
                    .shadow(color: .black.opacity(0.06), radius: 8, y: 2)
                    .scaleEffect(1 - CGFloat(depth) * 0.04, anchor: .bottom)
                    .offset(y: CGFloat(depth) * 12)
            }
        }
        .opacity(count > 0 ? 1 : 0)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    /// «¡ESTA!» or «HOY NO», more visible the further the card goes.
    @ViewBuilder
    private var stamp: some View {
        let progress = min(abs(offset.width) / threshold, 1)
        if offset.width > 0 {
            stampLabel("¡ESTA!", color: .accentColor).opacity(progress)
        } else if offset.width < 0 {
            stampLabel("HOY NO", color: .secondary).opacity(progress)
        }
    }

    private func stampLabel(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.title.weight(.heavy))
            .foregroundStyle(color)
            .padding(.horizontal, 12)
            .padding(.vertical, 4)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(color, lineWidth: 3))
            .padding(.top, 36)
            .accessibilityHidden(true)
    }

    private func drag(for card: RecipeCard) -> some Gesture {
        DragGesture()
            .onChanged { value in
                offset = value.translation
                isPastThreshold = abs(value.translation.width) > threshold
            }
            .onEnded { value in
                if value.translation.width > threshold {
                    choose(card)
                } else if value.translation.width < -threshold {
                    skip(card)
                } else {
                    withAnimation(.spring) { offset = .zero }
                }
                isPastThreshold = false
            }
    }

    private func buttons(for card: RecipeCard) -> some View {
        HStack(spacing: 24) {
            Button { skip(card) } label: {
                Label("Hoy no", systemImage: "xmark")
            }
            .buttonStyle(.bordered)

            Button { undo() } label: {
                Label("Deshacer", systemImage: "arrow.uturn.backward")
                    .labelStyle(.iconOnly)
            }
            .buttonStyle(.bordered)
            .disabled(!viewModel.canUndo)

            Button { choose(card) } label: {
                Label("¡Esta!", systemImage: "checkmark")
            }
            .buttonStyle(.borderedProminent)
        }
        .controlSize(.large)
        .disabled(isChoosing || viewModel.isSavingChoice)
    }

    private var finished: some View {
        ContentUnavailableView {
            Label("Ya las has visto todas", systemImage: "rectangle.stack")
        } description: {
            Text("Mira todas las recetas en lista o vuelve a empezar.")
        } actions: {
            Button("Ver como lista") { viewModel.displayMode = .list }
                .buttonStyle(.borderedProminent)
            Button("Empezar de nuevo") { viewModel.restartDeck() }
        }
    }

    // MARK: - Actions

    private func skip(_ card: RecipeCard) {
        fly(to: -1) { viewModel.discard(recipeId: card.id) }
    }

    private func choose(_ card: RecipeCard) {
        guard !isChoosing, !viewModel.isSavingChoice else { return }
        isChoosing = true
        fly(to: 1, resettingOffset: false) {
            Task {
                let saved = await viewModel.accept(recipeId: card.id)
                if saved || reduceMotion {
                    // Saved: the next card is already on top and just takes its place.
                    offset = .zero
                } else {
                    // Not saved: the same card comes back, so the user can try again.
                    withAnimation(.spring) { offset = .zero }
                }
                isChoosing = false
            }
        }
    }

    private func undo() {
        offset = .zero
        withAnimation(.spring) { viewModel.undoDiscard() }
    }

    /// Sends the card off screen to one side, then runs the action and puts the next card in place.
    /// With `resettingOffset: false` the action puts the card back itself, once it knows the outcome.
    private func fly(to direction: CGFloat, resettingOffset: Bool = true, then action: @escaping () -> Void) {
        guard !reduceMotion else {
            action()
            if resettingOffset { offset = .zero }
            return
        }
        withAnimation(.easeIn(duration: 0.2)) {
            offset = CGSize(width: direction * 600, height: offset.height)
        } completion: {
            action()
            if resettingOffset { offset = .zero }
        }
    }
}
