package com.audreyRetournayDiet.femSante.data.recommendation

import com.audreyRetournayDiet.femSante.room.type.DayQuality
import com.audreyRetournayDiet.femSante.room.type.DifficultyCause
import com.audreyRetournayDiet.femSante.room.type.PainZone
import com.audreyRetournayDiet.femSante.room.type.PhysicalActivity

/**
 * Entrée du [RecommendationEngine] : une photo de la saisie du journal, limitée aux seuls champs
 * que le moteur lit. Elle ne dépend pas de Room, pour pouvoir être partagée avec iOS.
 *
 * Chaque sous-état est nullable : `null` signifie « sous-état absent de la saisie », ce qui reste
 * distinct d'une saisie sans aucune donnée utile (instantané non nul dont les sous-états sont
 * vides). Les noms de champs reprennent ceux des entités Room pour garder le mapping lisible.
 */
data class JournalSnapshot(
    val generalState: GeneralSnapshot? = null,
    val symptomsState: SymptomsSnapshot? = null,
    val psychologicalState: PsychologicalSnapshot? = null,
    val contextState: ContextSnapshot? = null
)

data class GeneralSnapshot(val painLevel: Int)

data class SymptomsSnapshot(
    /** Ancienne saisie binaire : zones douloureuses sans intensité. */
    val localizedPains: List<PainZone> = emptyList(),
    val hasNausea: Boolean = false,
    /** Saisie par intensité : zone -> intensité (1 à 10). */
    val painByZone: Map<PainZone, Int> = emptyMap()
)

data class PsychologicalSnapshot(
    val dayQuality: DayQuality,
    val difficultyCauses: List<DifficultyCause> = emptyList(),
    val isEmotionallyDifficultDay: Boolean = false
)

data class ContextSnapshot(val physicalActivity: PhysicalActivity? = null)

/** Traduit l'état du jour en tags journal, pour le calcul d'intersection. */
fun JournalSnapshot.toJournalTags(): Set<JournalTag> {
    val tags = mutableSetOf<JournalTag>()

    symptomsState?.let { symptom ->
        // Zones douloureuses : ancienne saisie binaire ([localizedPains]) + nouvelle saisie
        // par intensité (clés de [painByZone]). L'ensemble déduplique naturellement.
        symptom.localizedPains.forEach { tags += JournalTag.Zone(it) }
        symptom.painByZone.keys.forEach { tags += JournalTag.Zone(it) }
        if (symptom.hasNausea) tags += JournalTag.Digestif
    }

    psychologicalState?.let { psy ->
        tags += JournalTag.Quality(psy.dayQuality)
        psy.difficultyCauses.forEach { tags += JournalTag.Cause(it) }
        if (psy.isEmotionallyDifficultDay) tags += JournalTag.EmotionallementDifficile
    }

    contextState?.let { context ->
        context.physicalActivity?.let { tags += JournalTag.Activity(it) }
    }

    return tags
}
