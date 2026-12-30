import Foundation
import Observation

/// Etat de l'ecran « Pour toi ». Equivalent de `PourToiUiState` (Android), limite pour l'instant
/// aux recommandations (la recette du jour et les micronutriments dependent du cycle : plus tard).
struct PourToiEtat: Equatable {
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
