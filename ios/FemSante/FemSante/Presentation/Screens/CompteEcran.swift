import SwiftUI

/// Mon compte branche sur la session.
struct CompteEcran: View {
    @Environment(SessionStore.self) private var session

    var body: some View { Contenu(session: session) }

    /// Separe pour creer le ViewModel une seule fois (il garde le texte saisi) avec la session en main.
    private struct Contenu: View {
        let session: SessionStore
        @State private var viewModel: ConnexionViewModel

        init(session: SessionStore) {
            self.session = session
            _viewModel = State(initialValue: ConnexionViewModel(session: session))
        }

        var body: some View {
            CompteView(viewModel: viewModel, compte: session.compte) { session.deconnecter() }
        }
    }
}
