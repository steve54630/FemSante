import SwiftUI

/// Mon compte branche sur la session. Atteint seulement connectee : sans session, la racine
/// affiche la connexion a la place de toute l'appli.
struct CompteEcran: View {
    @Environment(SessionStore.self) private var session

    var body: some View {
        if let compte = session.compte {
            CompteView(compte: compte) { session.deconnecter() }
        }
    }
}
