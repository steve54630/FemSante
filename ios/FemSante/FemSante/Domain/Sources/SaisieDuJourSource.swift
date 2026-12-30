import Foundation
import Observation

/// Lecture de la derniere saisie du jour. Le vrai depot (base chiffree) arrive a l'etape 4.
protocol SaisieDuJourSource {
    func saisieDuJour() async throws -> EntreeJournal?
}
