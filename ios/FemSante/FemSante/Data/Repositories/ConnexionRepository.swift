import Foundation

/// `POST /user/connect` (`UserManager.connectUser`, Android). Pas de renvoi automatique : une
/// requete d'authentification n'est pas faite pour etre rejouee, et le delai est de 15 s comme sur Android.
struct ConnexionRepository: ServiceConnexion {
    private let urlBase: URL?
    private let transport: TransportHTTP

    init(urlBase: URL? = ConfigApi.urlBase(), transport: TransportHTTP = TransportURLSession()) {
        self.urlBase = urlBase
        self.transport = transport
    }

    func connecter(email: String, motDePasse: String) async throws -> SessionUtilisateur {
        guard let urlBase else { throw ErreurConnexion(message: "Adresse du serveur non configurée") }
        var requete = URLRequest(url: urlBase.appending(path: "user/connect"), timeoutInterval: 15)
        requete.httpMethod = "POST"
        // Sans `Accept`, Laravel repond a un refus de validation par une redirection HTML.
        requete.setValue("application/json", forHTTPHeaderField: "Accept")
        requete.setValue("application/json", forHTTPHeaderField: "Content-Type")
        // Le mot de passe n'est jamais journalise.
        requete.httpBody = try? JSONSerialization.data(withJSONObject: ["email": email, "password": motDePasse])

        let data: Data, statut: Int
        do { (data, statut) = try await transport.envoyer(requete) }
        catch { throw ErreurConnexion(message: "Erreur de connexion au serveur") }

        if !(200..<300).contains(statut) {
            throw ErreurConnexion(message: ConnexionJSON.messageErreur(statut: statut, data: data)
                                  ?? "Erreur de connexion au serveur")
        }
        return try ConnexionJSON.decoder(data, email: email)
    }
}
