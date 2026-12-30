import SwiftUI

/// Connexion branchee sur la session.
struct ConnexionEcran: View {
    let session: SessionStore
    @State private var viewModel: ConnexionViewModel

    init(session: SessionStore) {
        self.session = session
        _viewModel = State(initialValue: ConnexionViewModel(session: session))
    }

    var body: some View { ConnexionView(viewModel: viewModel) }
}
