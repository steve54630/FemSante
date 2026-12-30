import Shared

/// **Seul point d'appel** du moteur Kotlin `RecommendationEngine`.
/// Equivalent de l'appel fait par `PourToiViewModel` cote Android.
///
/// Appels synchrones : le calcul prend quelques millisecondes, et les objets Kotlin ne sont pas
/// `Sendable`, donc on reste sur l'acteur principal (reglage par defaut du projet).
struct MoteurRecommandation {

    /// - Parameters:
    ///   - entree: derniere saisie connue, ou `nil` si aucune (le moteur renvoie alors tout le catalogue).
    ///   - catalogue: table contenu <-> tags (voir `CatalogueTags`). Vide = aucun contenu a proposer.
    func recommander(entree: EntreeJournal?, catalogue: CatalogueKotlin) -> [Recommandation] {
        let resultat = RecommendationEngine.shared.recommend(
            latestEntry: entree?.versKotlin(),
            catalog: catalogue as [ContentRef: Set<AnyHashable>]
        )
        return resultat.compactMap { reco in
            guard let type = TypeContenu(rawValue: reco.content.type.name) else { return nil }
            return Recommandation(type: type, id: reco.content.id, score: Int(reco.matchingTagCount))
        }
    }
}
