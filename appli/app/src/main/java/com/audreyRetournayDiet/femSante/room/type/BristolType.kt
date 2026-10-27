package com.audreyRetournayDiet.femSante.room.type

/**
 * Échelle de Bristol, standard médical de classification du transit intestinal (7 types).
 *
 * ### Rôle fonctionnel :
 * Qualifie le type de selles en cas de constipation (types 1 à 3) ou de diarrhée (types 5 à 7).
 * Seuls ces types sont proposés à la saisie (voir [typesFor]), d'où un [label] uniquement pour
 * eux (libellés neutres, validés par la diététicienne) ; le type 4 (transit idéal) n'est jamais
 * proposé mais reste lisible en base.
 */
enum class BristolType(val label: String? = null) {
    /** Type 1 : Selles dures, séparées. */
    TYPE_1("Petites boules dures et séparées"),

    /** Type 2 : En forme de saucisse mais grumeleuse. */
    TYPE_2("En forme de saucisse, grumeleuse"),

    /** Type 3 : Comme une saucisse avec des craquelures en surface. */
    TYPE_3("En forme de saucisse, avec des craquelures"),

    /** Type 4 : Comme une saucisse ou un serpent, lisse et molle (transit idéal). */
    TYPE_4,

    /** Type 5 : Morceaux mous avec des bords nets. */
    TYPE_5("Morceaux mous aux bords nets"),

    /** Type 6 : Morceaux pâteux aux bords déchiquetés. */
    TYPE_6("Morceaux pâteux, bords irréguliers"),

    /** Type 7 : Liquide, sans morceaux solides. */
    TYPE_7("Liquide, sans morceaux solides"),

    /** Aucune observation renseignée pour la journée. */
    NON_RENSEIGNE;

    /** « Type 3 — en forme de saucisse… » pour les listes, ou `null` si le type n'est pas proposé. */
    val displayName: String? get() = label?.let { "Type ${ordinal + 1} — ${it.replaceFirstChar { c -> c.lowercase() }}" }

    companion object {
        /** Types cohérents avec une constipation. */
        val CONSTIPATION_TYPES = listOf(TYPE_1, TYPE_2, TYPE_3)

        /** Types cohérents avec une diarrhée. */
        val DIARRHEA_TYPES = listOf(TYPE_5, TYPE_6, TYPE_7)

        /** Types à proposer selon les cases cochées (vide si aucune : pas de sélecteur). */
        fun typesFor(hasConstipation: Boolean, hasDiarrhea: Boolean): List<BristolType> =
            (if (hasConstipation) CONSTIPATION_TYPES else emptyList()) +
                (if (hasDiarrhea) DIARRHEA_TYPES else emptyList())
    }
}
