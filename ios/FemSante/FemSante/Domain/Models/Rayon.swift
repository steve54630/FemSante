import Foundation

/// Rayon de magasin, pour regrouper la liste de courses (`Rayon`, Android).
///
/// L'ordre de declaration suit un **parcours de magasin** classique (frais, conserves, sec, epices)
/// et sert d'ordre d'affichage des sections de la liste.
enum Rayon: CaseIterable, Hashable {
    case fruitsLegumes, boulangerie, cremerieOeufs, poissonnerie, conserves
    case epicerieSeche, huilesCondiments, epices, boissonsVegetales, autre

    var libelle: String {
        switch self {
        case .fruitsLegumes: "Fruits et légumes"
        case .boulangerie: "Boulangerie"
        case .cremerieOeufs: "Crèmerie et œufs"
        case .poissonnerie: "Poissonnerie"
        case .conserves: "Conserves et bocaux"
        case .epicerieSeche: "Épicerie sèche"
        case .huilesCondiments: "Huiles et condiments"
        case .epices: "Épices et aromates"
        case .boissonsVegetales: "Boissons végétales"
        case .autre: "Autre"
        }
    }

    /// Position dans le parcours magasin (equivalent de `ordinal`).
    var ordre: Int { Self.allCases.firstIndex(of: self) ?? Self.allCases.count }
}
