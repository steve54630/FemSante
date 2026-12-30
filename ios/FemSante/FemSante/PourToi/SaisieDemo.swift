import Foundation
import Shared

/// Source de saisie pilotee par le scenario choisi.
final class SaisieDemo: SaisieDuJourSource {
    var scenario: ScenarioDemo
    init(scenario: ScenarioDemo = .journeeDifficile) { self.scenario = scenario }

    func saisieDuJour() async throws -> EntreeJournal? { scenario.entree }
}
