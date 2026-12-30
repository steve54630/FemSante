import Foundation

/// Tags dietetiques proposes dans la feuille de filtres, dans l'ordre (`RecipeTags.ALL`, Android).
enum TagsRecettes {
    static let tous = [
        "Sans gluten", "Express", "Sans cuisson", "Végétarien", "Végétalien", "Sans produits laitiers",
        "Sans fruits à coque", "Riche en protéines", "Index Glycémique bas", "Riche en fer", "Confort digestif",
    ]
}

/// Filtre pur du catalogue (`RecipeFilter`, Android). Combinaison **ET** de trois criteres :
/// - categorie (`nil` = toutes) ;
/// - phase : si `phaseSeulement` et phase connue, seulement les recettes de cette phase (ou « Toutes ») ;
///   ignore si la phase est inconnue, pour ne jamais afficher un ecran vide inexplicable ;
/// - tags : la recette doit porter **tous** les tags coches (casse ignoree).
enum FiltreRecettes {
    static func filtrer(
        _ recettes: [Recette],
        categorie: CategorieRecette?,
        tags: Set<String>,
        phaseCourante: PhaseCycle?,
        phaseSeulement: Bool
    ) -> [Recette] {
        let libellePhase = phaseSeulement ? phaseCourante.libelleRecette : nil
        return recettes.filter { recette in
            (categorie == nil || recette.categorie == categorie)
                && (libellePhase.map { convient(recette, phase: $0) } ?? true)
                && tags.allSatisfy { tag in recette.tags.contains { $0.caseInsensitiveCompare(tag) == .orderedSame } }
        }
    }

    private static func convient(_ recette: Recette, phase: String) -> Bool {
        recette.phases.contains {
            $0.caseInsensitiveCompare(phase) == .orderedSame || $0.caseInsensitiveCompare(phaseRecetteToutes) == .orderedSame
        }
    }
}
