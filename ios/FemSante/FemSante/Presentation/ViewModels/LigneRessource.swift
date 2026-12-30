import Foundation

/// Ligne de l'ecran « Ressources » (`ResourceRow`, Android) : une fiche PDF (donnee) ou un raccourci
/// fixe vers un module natif (destination de navigation, pas du contenu : il ne vient donc pas du JSON).
enum LigneRessource: Equatable, Identifiable {
    case document(DocumentRessource)
    case micronutriments
    case fodmap

    var id: String {
        switch self {
        case .document(let document): "document.\(document.id)"
        case .micronutriments: "micronutriments"
        case .fodmap: "fodmap"
        }
    }

    /// `strings.xml` : `ebook` et `fodmap_title`.
    var titre: String {
        switch self {
        case .document(let document): document.titre
        case .micronutriments: "Les secrets des micronutriments"
        case .fodmap: "Guide FODMAP"
        }
    }

    /// Equivalents SF Symbols des icones Android (PDF, medicament, FODMAP).
    var icone: String {
        switch self {
        case .document: "doc.richtext"
        case .micronutriments: "pills"
        case .fodmap: "leaf"
        }
    }
}
