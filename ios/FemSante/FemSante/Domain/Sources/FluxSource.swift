import Foundation

/// Echec d'obtention (ou de lecture) d'un flux, avec le message deja lisible a afficher.
/// `sessionExpiree` : le serveur a refuse le jeton (401), il faut se reconnecter.
struct ErreurFlux: Error, Equatable {
    let message: String
    var sessionExpiree = false
}

/// Fournit l'URL signee de streaming d'un contenu (`VideoManager.getVideoUrl`, Android).
protocol ServiceFlux: Sendable {
    func urlDeLecture(titre: String, jeton: String?) async throws -> URL
}
