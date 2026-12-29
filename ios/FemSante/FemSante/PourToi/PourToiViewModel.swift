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

/// Lecture de la derniere saisie du jour. Le vrai depot (base chiffree) arrive a l'etape 4.
protocol SaisieDuJourSource {
    func saisieDuJour() async throws -> EntreeJournal?
}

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

extension Recommandation {
    /// Titre lisible tire de l'identifiant, comme `humanizeContentId` (Android) :
    /// retire « .pdf », remplace « _ » par un espace, premiere lettre en majuscule.
    var titre: String {
        var texte = id
        if texte.hasSuffix(".pdf") { texte.removeLast(4) }
        texte = texte.replacingOccurrences(of: "_", with: " ")
        return texte.prefix(1).uppercased() + texte.dropFirst()
    }
}
