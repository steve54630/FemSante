import Shared

/// Photo de la saisie du journal, limitee a ce que lit le moteur de recommandation.
///
/// Equivalent iOS de `JournalSnapshot` (module `:shared`). Chaque sous-etat est optionnel :
/// `nil` = « sous-etat absent de la saisie », distinct d'un sous-etat present mais vide.
/// Les champs gardent les noms des entites Room (decision D5) ; les enums sont les enums Kotlin
/// partages (une seule liste de zones, causes, etc. pour les deux plateformes).
struct EntreeJournal {
    var etatGeneral: EtatGeneral?
    var etatSymptomes: EtatSymptomes?
    var etatPsychologique: EtatPsychologique?
    var etatContexte: EtatContexte?

    struct EtatGeneral {
        var niveauDouleur: Int
    }

    struct EtatSymptomes {
        /// Ancienne saisie binaire : zones douloureuses sans intensite.
        var zonesLocalisees: [PainZone] = []
        var nausee: Bool = false
        /// Saisie par intensite : zone -> intensite (1 a 10).
        var douleurParZone: [PainZone: Int] = [:]
    }

    struct EtatPsychologique {
        var qualiteJournee: DayQuality
        var causesDifficulte: [DifficultyCause] = []
        /// A confirmer avec Audrey (passation, section 9) : `false` par defaut.
        var journeeEmotionnellementDifficile: Bool = false
    }

    struct EtatContexte {
        var activitePhysique: PhysicalActivity?
    }

    init(etatGeneral: EtatGeneral? = nil,
         etatSymptomes: EtatSymptomes? = nil,
         etatPsychologique: EtatPsychologique? = nil,
         etatContexte: EtatContexte? = nil) {
        self.etatGeneral = etatGeneral
        self.etatSymptomes = etatSymptomes
        self.etatPsychologique = etatPsychologique
        self.etatContexte = etatContexte
    }

    /// Conversion vers le type Kotlin attendu par le moteur.
    func versKotlin() -> JournalSnapshot {
        JournalSnapshot(
            generalState: etatGeneral.map { GeneralSnapshot(painLevel: Int32($0.niveauDouleur)) },
            symptomsState: etatSymptomes.map {
                SymptomsSnapshot(
                    localizedPains: $0.zonesLocalisees,
                    hasNausea: $0.nausee,
                    painByZone: $0.douleurParZone.mapValues { KotlinInt(int: Int32($0)) }
                )
            },
            psychologicalState: etatPsychologique.map {
                PsychologicalSnapshot(
                    dayQuality: $0.qualiteJournee,
                    difficultyCauses: $0.causesDifficulte,
                    isEmotionallyDifficultDay: $0.journeeEmotionnellementDifficile
                )
            },
            contextState: etatContexte.map { ContextSnapshot(physicalActivity: $0.activitePhysique) }
        )
    }
}
