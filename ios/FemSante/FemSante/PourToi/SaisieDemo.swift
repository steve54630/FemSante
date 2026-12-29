import Foundation
import Shared

/// Scenarios de demonstration pour juger l'ecran avant que la base existe (etape 4).
/// Presents seulement en DEBUG : l'appli finale lira la vraie saisie.
enum ScenarioDemo: String, CaseIterable, Identifiable {
    case aucuneSaisie = "Aucune saisie"
    case journeeCalme = "Journée calme"
    case journeeDifficile = "Journée difficile"
    case crise = "Crise (SOS)"
    case saisieVide = "Saisie vide"

    var id: String { rawValue }

    var entree: EntreeJournal? {
        switch self {
        case .aucuneSaisie:
            return nil
        case .journeeCalme:
            return EntreeJournal(
                etatGeneral: .init(niveauDouleur: 2),
                etatPsychologique: .init(qualiteJournee: .bonne))
        case .journeeDifficile:
            return EntreeJournal(
                etatGeneral: .init(niveauDouleur: 4),
                etatSymptomes: .init(nausee: true, douleurParZone: [.abdomen: 6, .bassin: 8]),
                etatPsychologique: .init(qualiteJournee: .mauvaise, causesDifficulte: [.stress]),
                etatContexte: .init(activitePhysique: .repos))
        case .crise:
            return EntreeJournal(
                etatGeneral: .init(niveauDouleur: 8),
                etatSymptomes: .init(douleurParZone: [.abdomen: 9]),
                etatPsychologique: .init(qualiteJournee: .mauvaise))
        case .saisieVide:
            return EntreeJournal()
        }
    }
}

/// Source de saisie pilotee par le scenario choisi.
final class SaisieDemo: SaisieDuJourSource {
    var scenario: ScenarioDemo
    init(scenario: ScenarioDemo = .journeeDifficile) { self.scenario = scenario }

    func saisieDuJour() async throws -> EntreeJournal? { scenario.entree }
}
