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
    private let recettes: RecettesSource?
    private let micronutriments: MicronutrimentsSource?
    private let phaseCourante: () -> PhaseCycle?
    private let aujourdhui: () -> JourCalendaire
    private let selection = SelectionPhaseKotlin()

    init(saisie: SaisieDuJourSource,
         catalogue: CatalogueSource,
         moteur: MoteurRecommandation = MoteurRecommandation(),
         recettes: RecettesSource? = nil,
         micronutriments: MicronutrimentsSource? = nil,
         phase: @escaping () -> PhaseCycle? = { nil },
         aujourdhui: @escaping () -> JourCalendaire = { .aujourdhui() }) {
        self.recettes = recettes
        self.micronutriments = micronutriments
        self.phaseCourante = phase
        self.aujourdhui = aujourdhui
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

        // La recette du jour et les micronutriments dependent de la phase du cycle, pas de la saisie : ils sont proposes
        // meme sans saisie du jour (comme Android). Date et phase sont relues a chaque rafraichissement.
        let phase = phaseCourante()
        let toutes = recettes?.toutes() ?? []
        let recetteDuJour = selection.recetteDuJour(phases: toutes.map(\.phases), phase: phase, jour: aujourdhui())
            .map { RecetteDuJour(recette: toutes[$0.index], personnalisee: $0.personnalisee) }
        let fiches = micronutriments?.fiches() ?? []
        let retenues = selection.micronutriments(phases: fiches.map(\.phases), phase: phase).map { fiches[$0] }

        etat = PourToiEtat(
            recetteDuJour: recetteDuJour,
            phase: phase.libelleRecette?.lowercased(),
            micronutriments: retenues,
            recommandations: recommandations,
            aSaisieAujourdhui: entree != nil,
            chargement: false
        )
    }
}
