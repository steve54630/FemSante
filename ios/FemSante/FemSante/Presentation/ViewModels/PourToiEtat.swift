import Foundation
import Observation

/// Etat de l'ecran « Pour toi ». Equivalent de `PourToiUiState` (Android).
/// La recette proposee pour la journee (`RecipeOfDay`, Android).
struct RecetteDuJour: Equatable {
    let recette: Recette
    /// `true` si elle vient de la phase du cycle, `false` pour un repli (phase inconnue ou aucune recette de la phase).
    let personnalisee: Bool
}

struct PourToiEtat: Equatable {
    var recetteDuJour: RecetteDuJour?
    /// Libelle de la phase courante en minuscules (« lutéale »), `nil` si elle n'est pas exploitable.
    var phase: String?
    /// Micronutriments de la phase, **sans repli** : vide = la carte est masquee.
    var micronutriments: [Micronutriment] = []
    var recommandations: [Recommandation] = []
    var aSaisieAujourdhui = false
    var chargement = true

    /// La recommandation la mieux notee, mise en avant (« Ton geste du jour »).
    var gesteDuJour: Recommandation? { recommandations.first }
    /// Le reste, limite comme sur Android (`MAX_RECOMMENDATIONS_DISPLAYED = 5`).
    var autresRecommandations: [Recommandation] {
        Array(recommandations.dropFirst().prefix(PourToiEtat.maxAutres))
    }
    static let maxAutres = 5
}
