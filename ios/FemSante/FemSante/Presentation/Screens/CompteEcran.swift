import SwiftUI

/// Mon compte branche sur la session. Atteint seulement connectee : sans session, la racine
/// affiche la connexion a la place de toute l'appli.
struct CompteEcran: View {
    @Environment(SessionStore.self) private var session
    @Environment(ServicesCycle.self) private var cycle

    var body: some View {
        if let compte = session.compte {
            NavigationStack {
                CompteView(compte: compte, reglages: cycle.reglages) { session.deconnecter() }
                    .toolbar(.hidden, for: .navigationBar)
            }
            .tint(Color.bleuApp)
        }
    }
}
