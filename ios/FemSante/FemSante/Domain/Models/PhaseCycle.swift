import Foundation

/// Phase du cycle (miroir de `CyclePhase`). Le calcul reel viendra avec l'ecran Calendrier.
enum PhaseCycle: CaseIterable {
    case menstruelle, folliculaire, ovulation, luteale, indeterminee

    /// Libelle utilise dans `recipes.json` (`toRecipePhaseLabel` cote Android) ; `nil` si phase inconnue.
    var libelleRecette: String? {
        switch self {
        case .menstruelle: "Menstruelle"
        case .folliculaire: "Folliculaire"
        case .ovulation: "Ovulatoire"
        case .luteale: "Lutéale"
        case .indeterminee: nil
        }
    }
}

extension PhaseCycle {
    /// Libelle affiche dans le detail d'un jour (`cycle_phase_*`, Android). Distinct de `libelleRecette` :
    /// ici « Ovulation » et la phase indeterminee est nommee.
    var libelleAffiche: String {
        switch self {
        case .menstruelle: "Menstruelle"
        case .folliculaire: "Folliculaire"
        case .ovulation: "Ovulation"
        case .luteale: "Lutéale"
        case .indeterminee: "Indéterminée"
        }
    }
}

extension Optional where Wrapped == PhaseCycle {
    var libelleRecette: String? { self?.libelleRecette }
}

/// Une recette convient a toutes les phases si elle porte ce libelle (`RECIPE_PHASE_ALL`).
let phaseRecetteToutes = "Toutes"
