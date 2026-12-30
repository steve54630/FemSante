import Shared

/// De la journee lue en base (`JourneeJournal`) a la photo que lit le moteur de recommandation
/// (`DailyEntryFull.toJournalSnapshot()`, Android) : seulement 4 sous-etats, et seulement les champs utiles.
extension EntreeJournal {
    init(_ journee: JourneeJournal) {
        self.init(
            etatGeneral: journee.general.map { EtatGeneral(niveauDouleur: $0.douleur) },
            etatSymptomes: journee.symptomes.map { s in
                EtatSymptomes(zonesLocalisees: s.zones, nausee: s.nausees,
                              // Une zone repetee garde sa derniere intensite (la saisie n'en ecrit qu'une par zone).
                              douleurParZone: Dictionary(s.douleurParZone.map { ($0.zone, $0.niveau) }, uniquingKeysWith: { _, derniere in derniere }))
            },
            etatPsychologique: journee.psychologique.map {
                // `isEmotionallyDifficultDay` : colonne Room jamais ecrite par la saisie (Android comme iOS), donc `false`.
                // Question ouverte avec Audrey (passation, section 9).
                EtatPsychologique(qualiteJournee: $0.humeur, causesDifficulte: $0.causes)
            },
            etatContexte: journee.contexte.map { EtatContexte(activitePhysique: $0.activite) }
        )
    }
}
