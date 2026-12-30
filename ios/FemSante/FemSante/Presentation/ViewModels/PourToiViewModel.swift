import Foundation
import Observation

/// Equivalent de `PourToiViewModel` (Android, `@HiltViewModel`) : constructeur explicite au lieu de Hilt.
///
/// Comme sur Android : lecture **explicite** de la saisie a chaque `rafraichir()`, et repli
/// silencieux si elle est illisible (« zero anxiete », pas de message d'erreur).
@MainActor
@Observable
final class PourToiViewModel {
    private(set) var etat = PourToiEtat()

    private let saisie: SaisieDuJourSource
    private let catalogue: CatalogueSource
    private let moteur: MoteurRecommandation

    init(saisie: SaisieDuJourSource,
         catalogue: CatalogueSource,
         moteur: MoteurRecommandation = MoteurRecommandation()) {
        self.saisie = saisie
        self.catalogue = catalogue
        self.moteur = moteur
    }

    func rafraichir() async {
        etat.chargement = true

        let entree: EntreeJournal?
        do {
            entree = try await saisie.saisieDuJour()
        } catch {
            entree = nil // repli silencieux volontaire
        }

        // Sans saisie du jour, aucune recommandation : on affiche le bandeau incitatif (comme Android).
        let recommandations = entree.map {
            moteur.recommander(entree: $0, catalogue: catalogue.catalogue())
        } ?? []

        etat = PourToiEtat(
            recommandations: recommandations,
            aSaisieAujourdhui: entree != nil,
            chargement: false
        )
    }
}
