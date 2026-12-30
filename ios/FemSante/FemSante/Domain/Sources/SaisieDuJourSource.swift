import Foundation
import Observation

/// Lecture de la saisie du jour : `SaisieDuJourRepository` (base chiffree) ; `SaisieDemo` en DEBUG.
protocol SaisieDuJourSource {
    func saisieDuJour() async throws -> EntreeJournal?
}
