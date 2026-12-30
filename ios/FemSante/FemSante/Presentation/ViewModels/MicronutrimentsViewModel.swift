import Foundation
import Observation

/// Etat de l'ecran Micronutriments (`MicronutrientsActivity`, Android) : mode Fiches ou Interactions,
/// groupe selectionne, et acces premium (cadenas au tap).
@MainActor @Observable
final class MicronutrimentsViewModel {
    enum Mode: String, CaseIterable, Identifiable {
        case fiches = "Fiches", interactions = "Interactions"
        var id: String { rawValue }
    }

    private let catalogue: [Micronutriment]
    private let acces: AccesContenuSource
    let interactions: [InteractionMedicament]

    var mode: Mode = .fiches
    var groupe: GroupeNutriment?

    init(source: MicronutrimentsSource, acces: AccesContenuSource) {
        catalogue = source.fiches()
        interactions = source.interactions()
        self.acces = acces
    }

    var groupes: [GroupeNutriment] { FiltreMicronutriments.groupes(de: catalogue) }
    var fiches: [Micronutriment] { FiltreMicronutriments.filtrer(catalogue, groupe: groupe) }

    /// Contenu local : le verrou premium se joue au tap, avant d'ouvrir la fiche.
    func estVerrouillee(_ fiche: Micronutriment) -> Bool { fiche.estPremium && !acces.aAcces }
}
