import Foundation
import Observation

/// Session de l'utilisatrice : connexion, deconnexion, reprise au lancement. Le droit d'acces du
/// compte est pousse dans `AccesContenuStore`, que tous les ecrans lisent.
///
/// Ecart assume avec Android : on ne garde **pas** le mot de passe (Android le stocke pour se
/// reconnecter en silence sur un 401). Ici, un jeton expire = retour a l'ecran de connexion.
@MainActor @Observable
final class SessionStore {
    private(set) var session: SessionUtilisateur?
    var compte: CompteUtilisateur? { session?.compte }
    var jeton: String? { session?.jeton }

    private let service: ServiceConnexion
    private let stockage: StockageSession
    private let acces: AccesContenuStore

    init(service: ServiceConnexion, stockage: StockageSession, acces: AccesContenuStore) {
        self.service = service
        self.stockage = stockage
        self.acces = acces
        session = stockage.lire()
        acces.accesCompte = session?.compte.aAccesContenu ?? false
    }

    func connecter(email: String, motDePasse: String) async throws {
        let nouvelle = try await service.connecter(email: email, motDePasse: motDePasse)
        stockage.ecrire(nouvelle)
        session = nouvelle
        acces.accesCompte = nouvelle.compte.aAccesContenu
    }

    func deconnecter() {
        stockage.effacer()
        session = nil
        acces.accesCompte = false
    }
}
