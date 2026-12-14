package com.audreyRetournayDiet.femSante.data.recommendation

import com.audreyRetournayDiet.femSante.room.dto.DailyEntryFull

/**
 * Construit l'entrée du [RecommendationEngine] depuis la saisie Room. Ce mapper reste côté
 * Android : il est le seul à connaître [DailyEntryFull].
 */
fun DailyEntryFull.toJournalSnapshot(): JournalSnapshot = JournalSnapshot(
    generalState = generalState?.let { GeneralSnapshot(painLevel = it.painLevel) },
    symptomsState = symptomsState?.let {
        SymptomsSnapshot(
            localizedPains = it.localizedPains,
            hasNausea = it.hasNausea,
            painByZone = it.painByZone
        )
    },
    psychologicalState = psychologicalState?.let {
        PsychologicalSnapshot(
            dayQuality = it.dayQuality,
            difficultyCauses = it.difficultyCauses,
            isEmotionallyDifficultDay = it.isEmotionallyDifficultDay
        )
    },
    contextState = contextState?.let { ContextSnapshot(physicalActivity = it.physicalActivity) }
)
