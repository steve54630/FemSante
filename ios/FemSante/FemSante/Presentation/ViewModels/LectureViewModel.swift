import Foundation
import Observation

/// Obtention de l'URL de flux d'un contenu (`VideoViewModel` / `AudioViewModel`, Android). Un 401
/// vide la session : on revient a la connexion (iOS ne garde pas le mot de passe pour se
/// reconnecter en silence, a la difference d'Android).
@MainActor @Observable
final class LectureViewModel {
    enum Etat: Equatable {
        case chargement
        case pret(URL)
        case erreur(String)
    }

    let contenu: ContenuMedia
    private(set) var etat: Etat = .chargement

    private let flux: ServiceFlux
    private let jeton: () -> String?
    private let sessionExpiree: () -> Void

    init(contenu: ContenuMedia, flux: ServiceFlux, jeton: @escaping () -> String?, sessionExpiree: @escaping () -> Void) {
        self.contenu = contenu
        self.flux = flux
        self.jeton = jeton
        self.sessionExpiree = sessionExpiree
    }

    func charger() async {
        etat = .chargement
        do {
            etat = .pret(try await flux.urlDeLecture(titre: contenu.titre, jeton: jeton()))
        } catch let erreur as ErreurFlux {
            etat = .erreur(erreur.message)
            if erreur.sessionExpiree { sessionExpiree() }
        } catch {
            etat = .erreur(FluxRepository.messageGenerique)
        }
    }

    /// Le flux a ete obtenu mais le lecteur n'arrive pas a le lire.
    func signalerErreurLecture(_ message: String) { etat = .erreur(message) }
}
