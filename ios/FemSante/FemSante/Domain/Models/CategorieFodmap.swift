import Foundation

/// Grande famille alimentaire (`FodmapCategory`, Android) : metadonnee affichee, pas un filtre.
enum CategorieFodmap: String, Decodable, CaseIterable {
    case fruits = "FRUITS"
    case fruitsACoque = "FRUITS_A_COQUE"
    case legumes = "LEGUMES"
    case feculents = "FECULENTS"
    case legumineuses = "LEGUMINEUSES"
    case produitsLaitiers = "PRODUITS_LAITIERS"
    case sucres = "SUCRES"
    case edulcorants = "EDULCORANTS"
    case condiments = "CONDIMENTS"
    case boissons = "BOISSONS"
    case proteines = "PROTEINES"
    case divers = "DIVERS"
    case matieresGrasses = "MATIERES_GRASSES"

    var libelle: String {
        switch self {
        case .fruits: "Fruits"
        case .fruitsACoque: "Fruits à coque"
        case .legumes: "Légumes"
        case .feculents: "Féculents"
        case .legumineuses: "Légumineuses"
        case .produitsLaitiers: "Produits laitiers"
        case .sucres: "Sucres"
        case .edulcorants: "Édulcorants"
        case .condiments: "Condiments"
        case .boissons: "Boissons"
        case .proteines: "Protéines"
        case .divers: "Divers"
        case .matieresGrasses: "Matières grasses"
        }
    }
}
