package com.audreyRetournayDiet.femSante.room.type

/**
 * Texte lisible du transit du jour, partagé par le résumé du jour et le PDF médecin :
 * « constipation (type 2 : en forme de saucisse, grumeleuse) » ou « diarrhée (type 7 : …) », ou
 * `null` si rien à signaler. Le type n'est affiché que s'il est cohérent avec le choix
 * ([BristolType.CONSTIPATION_TYPES] pour la constipation, [BristolType.DIARRHEA_TYPES] pour la diarrhée).
 */
fun transitText(hasConstipation: Boolean, hasDiarrhea: Boolean, stoolType: BristolType): String? {
    fun detail(types: List<BristolType>): String {
        val label = stoolType.label?.lowercase()?.takeIf { stoolType in types } ?: return ""
        return " (type ${stoolType.ordinal + 1} : $label)"
    }

    val parts = buildList {
        if (hasConstipation) add("constipation" + detail(BristolType.CONSTIPATION_TYPES))
        if (hasDiarrhea) add("diarrhée" + detail(BristolType.DIARRHEA_TYPES))
    }
    return parts.joinToString(" · ").ifEmpty { null }
}
