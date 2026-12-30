import Foundation
import Observation

/// Formulaire de connexion (`LoginFragment`, Android) : validation locale, appel, message d'erreur.
@MainActor @Observable
final class ConnexionViewModel {
    var email = ""
    var motDePasse = ""
    private(set) var enCours = false
    private(set) var erreur: String?

    private let session: SessionStore

    init(session: SessionStore) { self.session = session }

    func seConnecter() async {
        let adresse = email.trimmingCharacters(in: .whitespaces)
        let secret = motDePasse.trimmingCharacters(in: .whitespaces)
        guard !adresse.isEmpty, !secret.isEmpty else {
            erreur = "Veuillez saisir les champs demandés"
            return
        }
        enCours = true
        erreur = nil
        do {
            try await session.connecter(email: adresse, motDePasse: secret)
            motDePasse = ""
        } catch {
            erreur = (error as? ErreurConnexion)?.message ?? "Une erreur inattendue est survenue"
        }
        enCours = false
    }
}
