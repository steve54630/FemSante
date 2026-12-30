import Foundation

/// Compte connecte (`AppUser`, Android), sans le mot de passe : iOS ne le garde jamais.
struct CompteUtilisateur: Codable, Equatable {
    let email: String
    /// A-t-elle acces aux contenus premium ? (cle API `acces`, deja calculee par le serveur :
    /// abonnement actif, essai ou a vie.) C'est le critere de verrouillage.
    let aAccesContenu: Bool
    /// Abonnement **a vie** (cle API « A vie ») : information d'affichage, pas un critere d'acces.
    let aVie: Bool
}

/// Compte + jeton personnel (Sanctum) : ce qu'on garde dans le Trousseau.
struct SessionUtilisateur: Codable, Equatable {
    let jeton: String
    let compte: CompteUtilisateur
}
