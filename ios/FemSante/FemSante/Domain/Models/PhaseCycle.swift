import Foundation
import Shared

/// Phase du cycle (miroir de `CyclePhase`). Le calcul reel viendra avec l'ecran Calendrier.
enum PhaseCycle: CaseIterable {
    case menstruelle, folliculaire, ovulation, luteale, indeterminee

    /// Libelle utilise dans `recipes.json` et `micronutrients.json` : celui de `PhaseSelection.label` (`:shared`), le meme
    /// qu'Android ; `nil` si phase inconnue.
    var libelleRecette: String? { PhaseSelection.shared.label(phase: versKotlin) }

    var versKotlin: CyclePhase {
        switch self {
        case .menstruelle: .menstruelle
        case .folliculaire: .folliculaire
        case .ovulation: .ovulation
        case .luteale: .luteale
        case .indeterminee: .indeterminee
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
