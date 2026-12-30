package com.audreyRetournayDiet.femSante.data.phase

import com.audreyRetournayDiet.femSante.cycle.CyclePhase

/**
 * Choix des contenus selon la phase du cycle, **partagé Android / iOS** : « Ta recette du jour », « Pour ta phase »
 * (micronutriments) et le filtre « Ma phase » des recettes.
 *
 * Les modèles `Recipe` et `Micronutrient` restent propres à chaque plateforme : la règle ne voit que les
 * **libellés de phase** de chaque contenu (le champ `phase` des JSON) et répond par des **positions** dans la liste
 * reçue, que la plateforme applique à son propre modèle.
 */
object PhaseSelection {

    /** Libellé « fourre-tout » : un contenu ainsi tagué convient à toutes les phases (`recipes.json`, `micronutrients.json`). */
    const val ALL_PHASES = "Toutes"

    /**
     * Libellé de la phase tel qu'écrit dans les JSON, ou `null` si la phase n'est pas exploitable
     * ([CyclePhase.INDETERMINEE] ou `null`) : mieux vaut ne rien afficher qu'une information fausse (« zéro anxiété »).
     */
    fun label(phase: CyclePhase?): String? = when (phase) {
        CyclePhase.MENSTRUELLE -> "Menstruelle"
        CyclePhase.FOLLICULAIRE -> "Folliculaire"
        CyclePhase.OVULATION -> "Ovulatoire"
        CyclePhase.LUTEALE -> "Lutéale"
        CyclePhase.INDETERMINEE, null -> null
    }

    /** `true` si un contenu aux phases [contentPhases] convient au libellé [label] (casse ignorée, « Toutes » convient toujours). */
    fun matches(contentPhases: List<String>, label: String): Boolean =
        contentPhases.any { it.equals(label, ignoreCase = true) || it.equals(ALL_PHASES, ignoreCase = true) }

    /**
     * La recette du jour, de façon **pure et déterministe**.
     *
     * - Candidates : les recettes dont la phase correspond à la phase courante (ou « Toutes »).
     * - Repli : phase inconnue ou aucune recette correspondante → tout le catalogue ([RecipePick.personalized] = `false`).
     * - Choix : `epochDay % taille` → la même recette toute la journée, une rotation d'un jour à l'autre.
     *
     * @param recipePhases les phases de chaque recette, dans l'ordre du catalogue (cet ordre fait le résultat).
     * @param epochDay le jour (jours depuis le 1er janvier 1970).
     * @return `null` si le catalogue est vide.
     */
    fun recipeOfDay(recipePhases: List<List<String>>, phase: CyclePhase?, epochDay: Long): RecipePick? {
        if (recipePhases.isEmpty()) return null
        val label = label(phase)
        val candidates = if (label == null) emptyList() else recipePhases.indices.filter { matches(recipePhases[it], label) }
        val personalized = candidates.isNotEmpty()
        val index = epochDay.mod(if (personalized) candidates.size else recipePhases.size) // toujours >= 0
        return RecipePick(if (personalized) candidates[index] else index, personalized)
    }

    /**
     * Les micronutriments adaptés à la phase, **sans repli** : phase inconnue ou aucune fiche taguée → liste vide
     * (la carte reste masquée plutôt que d'afficher une sélection hors sujet : décision produit).
     *
     * @return les positions retenues, dans l'ordre reçu.
     */
    fun micronutrients(nutrientPhases: List<List<String>>, phase: CyclePhase?): List<Int> {
        val label = label(phase) ?: return emptyList()
        return nutrientPhases.indices.filter { matches(nutrientPhases[it], label) }
    }
}

/** La recette du jour : sa position dans la liste reçue, et si elle vient de la phase (`true`) ou d'un repli (`false`). */
data class RecipePick(val index: Int, val personalized: Boolean)
