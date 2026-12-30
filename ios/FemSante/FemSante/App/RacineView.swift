import SwiftUI

/// Racine : sans session, l'ecran de connexion seul (pas de barre d'onglets, on n'est pas dans
/// l'appli) ; connectee, l'appli. Se deconnecter ramene ici. Equivalent de `LoginActivity` puis `HomeActivity`.
struct RacineView: View {
    @Environment(SessionStore.self) private var session

    var body: some View {
        if session.compte != nil || contourneLaConnexion {
            ContentView()
        } else {
            ConnexionEcran(session: session)
        }
    }

    /// DEBUG : `-sansConnexion YES` ouvre l'appli sans compte pour verifier les ecrans.
    private var contourneLaConnexion: Bool {
        #if DEBUG
        UserDefaults.standard.bool(forKey: "sansConnexion")
        #else
        false
        #endif
    }
}
