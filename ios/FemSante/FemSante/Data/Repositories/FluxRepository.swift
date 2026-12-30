import Foundation

/// `GET /video/generate-url?video=<titre>` avec le jeton Bearer (`VideoManager`, Android). Le meme
/// point d'entree sert les videos et les audios. Le serveur verifie l'abonnement.
struct FluxRepository: ServiceFlux {
    private let urlBase: URL?
    private let transport: TransportHTTP

    init(urlBase: URL? = ConfigApi.urlBase(), transport: TransportHTTP = TransportURLSession()) {
        self.urlBase = urlBase
        self.transport = transport
    }

    /// Service reel, ou (DEBUG, `-fluxDemo YES`) un flux de test public pour voir les lecteurs sans compte.
    static func parDefaut() -> ServiceFlux {
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "fluxDemo") { return FluxDemo() }
        #endif
        return FluxRepository()
    }

    func urlDeLecture(titre: String, jeton: String?) async throws -> URL {
        guard let jeton, !jeton.isEmpty else { throw ErreurFlux(message: Self.messageSession, sessionExpiree: true) }
        guard let urlBase else { throw ErreurFlux(message: "Adresse du serveur non configurée") }

        var composants = URLComponents(url: urlBase.appending(path: "video/generate-url"), resolvingAgainstBaseURL: false)
        composants?.queryItems = [URLQueryItem(name: "video", value: titre)] // encode accents et espaces
        guard let url = composants?.url else { throw ErreurFlux(message: Self.messageGenerique) }

        var requete = URLRequest(url: url, timeoutInterval: 15)
        requete.setValue("Bearer \(jeton)", forHTTPHeaderField: "Authorization")
        // Sans `Accept`, Laravel repond a un 401 par une redirection HTML vers « login ».
        requete.setValue("application/json", forHTTPHeaderField: "Accept")

        let data: Data, statut: Int
        do { (data, statut) = try await transport.envoyer(requete) }
        catch let erreur as URLError where erreur.code == .notConnectedToInternet || erreur.code == .networkConnectionLost {
            throw ErreurFlux(message: "Pas de connexion internet. Vérifie ton réseau et réessaie.")
        } catch { throw ErreurFlux(message: Self.messageGenerique) }

        switch statut {
        case 200..<300: break
        case 401: throw ErreurFlux(message: Self.messageSession, sessionExpiree: true)
        case 403: throw ErreurFlux(message: "Abonnement requis pour voir cette vidéo")
        case 404: throw ErreurFlux(message: "Vidéo introuvable sur le serveur")
        default: throw ErreurFlux(message: Self.messageGenerique)
        }

        guard let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
              let adresse = json["url"] as? String else {
            throw ErreurFlux(message: "Erreur technique lors de la préparation de la vidéo")
        }
        guard let lien = URL(string: adresse.trimmingCharacters(in: .whitespaces)), lien.scheme != nil else {
            throw ErreurFlux(message: "Lien de lecture invalide")
        }
        return lien
    }

    static let messageSession = "Accès refusé : votre session a expiré"
    static let messageGenerique = "Impossible de charger la vidéo pour le moment"
}
