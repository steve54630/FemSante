import Foundation
import Shared

enum ErreurCatalogue: Error, Equatable {
    /// Le JSON n'est pas une liste valide.
    case jsonIllisible
    /// Une valeur d'enum n'existe pas (ex. zone "GENOU"). Meme comportement que `valueOf` cote Android.
    case valeurInconnue(champ: String, valeur: String)
}
