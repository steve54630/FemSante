import Foundation

/// Regroupe les fiches par categorie, dans l'ordre de l'enum ; une categorie sans fiche n'a pas de section
/// (`buildRows`, Android). Le lien du lexique ferme la section Phytotherapie.
enum SectionsNaturo {
    static func construire(_ fiches: [FicheNaturo]) -> [SectionNaturo] {
        CategorieNaturo.allCases.compactMap { categorie in
            let deLaCategorie = fiches.filter { $0.categorie == categorie }
            return deLaCategorie.isEmpty
                ? nil
                : SectionNaturo(categorie: categorie, fiches: deLaCategorie, avecLexique: categorie == .phytotherapie)
        }
    }
}
