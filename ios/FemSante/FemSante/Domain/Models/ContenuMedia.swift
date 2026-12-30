import Foundation

/// Un contenu de bien-etre, video ou audio (`MediaItem`, Android).
///
/// `titre` est a la fois le libelle affiche **et** la cle qui sert a demander le flux au serveur :
/// il doit rester identique a celui d'Android et du backend.
struct ContenuMedia: Hashable, Identifiable {
    let titre: String
    let type: TypeMedia
    let categorie: CategorieMedia
    let module: ModuleMedia
    let estPremium: Bool
    /// La video s'accompagne d'une fiche PDF embarquee, nommee `<titre>.pdf` (art-therapie).
    let aPdf: Bool

    var id: String { "\(module.rawValue)/\(type.rawValue)/\(titre)" }
    var nomPdf: String { "\(titre).pdf" }
}
