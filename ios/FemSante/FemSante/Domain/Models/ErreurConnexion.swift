import Foundation

/// Echec de connexion, avec un message deja lisible en francais (affiche tel quel).
struct ErreurConnexion: LocalizedError, Equatable {
    let message: String
    var errorDescription: String? { message }
}
