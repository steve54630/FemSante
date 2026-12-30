import Foundation

/// Droit d'acces au contenu premium (`UserStore.hasContentAccess()`, Android : cle API `acces`).
/// Commun a toute l'appli : Recettes, Micronutriments... se verrouillent de la meme facon.
@MainActor
protocol AccesContenuSource: AnyObject {
    var aAcces: Bool { get }
}
