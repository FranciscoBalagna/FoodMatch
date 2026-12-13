import SwiftUI

/// Shown when the database cannot be opened at launch. Nothing is deleted: trying again
/// opens the same store, so the user's data is still there if the problem goes away.
struct StartupErrorView: View {
    let retry: () -> Void

    var body: some View {
        ContentUnavailableView {
            Label("No se pueden abrir tus datos", systemImage: "exclamationmark.triangle")
        } description: {
            Text("No se ha borrado nada. Prueba otra vez y, si sigue pasando, reinicia el iPhone.")
        } actions: {
            Button("Probar otra vez", action: retry)
                .buttonStyle(.borderedProminent)
        }
    }
}

#Preview {
    StartupErrorView {}
}
