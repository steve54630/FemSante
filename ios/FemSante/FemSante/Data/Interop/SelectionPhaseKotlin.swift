import Shared

/// **Seul point d'appel** de `PhaseSelection` (`:shared`) : la recette du jour, les micronutriments de la phase, le
/// libelle de phase et la correspondance (« Toutes » convient a chaque phase) sont ceux d'Android. Les modeles
/// `Recette` et `Micronutriment` restent en Swift : la regle ne voit que leurs libelles de phase et repond par des positions.
struct SelectionPhaseKotlin {

    struct ChoixRecette: Equatable {
        /// Position de la recette dans la liste donnee.
        let index: Int
        /// `true` si elle vient de la phase, `false` s'il s'agit d'un repli sur tout le catalogue.
        let personnalisee: Bool
    }

    /// `nil` si le catalogue est vide.
    func recetteDuJour(phases: [[String]], phase: PhaseCycle?, jour: JourCalendaire) -> ChoixRecette? {
        PhaseSelection.shared.recipeOfDay(recipePhases: phases, phase: phase?.versKotlin, epochDay: jour.jourEpoch)
            .map { ChoixRecette(index: Int($0.index), personnalisee: $0.personalized) }
    }

    /// Positions retenues, **sans repli** : phase inconnue ou aucune fiche = liste vide.
    func micronutriments(phases: [[String]], phase: PhaseCycle?) -> [Int] {
        PhaseSelection.shared.micronutrients(nutrientPhases: phases, phase: phase?.versKotlin).map { $0.intValue }
    }

    func convient(phases: [String], libelle: String) -> Bool {
        PhaseSelection.shared.matches(contentPhases: phases, label: libelle)
    }
}
