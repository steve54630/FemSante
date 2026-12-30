import Foundation

/// Authentification aupres du serveur (`UserManager.connectUser`, Android).
protocol ServiceConnexion: Sendable {
    /// - Throws: `ErreurConnexion` avec le message a afficher.
    func connecter(email: String, motDePasse: String) async throws -> SessionUtilisateur
}

/// Ou la session est conservee entre deux lancements (le Trousseau en production).
protocol StockageSession {
    func lire() -> SessionUtilisateur?
    func ecrire(_ session: SessionUtilisateur)
    func effacer()
}
