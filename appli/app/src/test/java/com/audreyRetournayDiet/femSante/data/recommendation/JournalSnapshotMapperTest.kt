package com.audreyRetournayDiet.femSante.data.recommendation

import com.audreyRetournayDiet.femSante.room.dto.DailyEntryFull
import com.audreyRetournayDiet.femSante.room.entity.ContextStateEntity
import com.audreyRetournayDiet.femSante.room.entity.DailyEntryEntity
import com.audreyRetournayDiet.femSante.room.entity.GeneralStateEntity
import com.audreyRetournayDiet.femSante.room.entity.PsychologicalStateEntity
import com.audreyRetournayDiet.femSante.room.entity.SymptomStateEntity
import com.audreyRetournayDiet.femSante.room.type.DayQuality
import com.audreyRetournayDiet.femSante.room.type.DifficultyCause
import com.audreyRetournayDiet.femSante.room.type.PainZone
import com.audreyRetournayDiet.femSante.room.type.PhysicalActivity
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Test

/** Vérifie que le passage par [JournalSnapshot] conserve toutes les données lues par le moteur. */
class JournalSnapshotMapperTest {

    private val base = DailyEntryEntity(userId = "u", date = 0L)

    @Test
    fun `une saisie complete est recopiee champ par champ`() {
        val full = DailyEntryFull(
            dailyEntry = base,
            generalState = GeneralStateEntity(entryId = 0L, painLevel = 7),
            psychologicalState = PsychologicalStateEntity(
                entryId = 0L,
                dayQuality = DayQuality.MAUVAISE,
                difficultyCauses = listOf(DifficultyCause.STRESS),
                isEmotionallyDifficultDay = true
            ),
            symptomsState = SymptomStateEntity(
                entryId = 0L,
                localizedPains = listOf(PainZone.BASSIN),
                hasNausea = true,
                painByZone = mapOf(PainZone.LOMBAIRES to 8)
            ),
            contextState = ContextStateEntity(entryId = 0L, physicalActivity = PhysicalActivity.SPORT)
        )

        val snapshot = full.toJournalSnapshot()

        assertEquals(GeneralSnapshot(painLevel = 7), snapshot.generalState)
        assertEquals(
            SymptomsSnapshot(
                localizedPains = listOf(PainZone.BASSIN),
                hasNausea = true,
                painByZone = mapOf(PainZone.LOMBAIRES to 8)
            ),
            snapshot.symptomsState
        )
        assertEquals(
            PsychologicalSnapshot(
                dayQuality = DayQuality.MAUVAISE,
                difficultyCauses = listOf(DifficultyCause.STRESS),
                isEmotionallyDifficultDay = true
            ),
            snapshot.psychologicalState
        )
        assertEquals(ContextSnapshot(physicalActivity = PhysicalActivity.SPORT), snapshot.contextState)
    }

    @Test
    fun `un sous-etat absent reste absent et la saisie reste non nulle`() {
        val full = DailyEntryFull(
            dailyEntry = base,
            generalState = null,
            psychologicalState = null,
            symptomsState = null,
            contextState = null
        )

        val snapshot = full.toJournalSnapshot()

        assertNotNull(snapshot)
        assertNull(snapshot.generalState)
        assertNull(snapshot.symptomsState)
        assertNull(snapshot.psychologicalState)
        assertNull(snapshot.contextState)
    }

    @Test
    fun `les tags du snapshot couvrent zones, nausee, qualite, causes, emotion et activite`() {
        val snapshot = JournalSnapshot(
            symptomsState = SymptomsSnapshot(
                localizedPains = listOf(PainZone.BASSIN),
                hasNausea = true,
                painByZone = mapOf(PainZone.BASSIN to 5, PainZone.LOMBAIRES to 2)
            ),
            psychologicalState = PsychologicalSnapshot(
                dayQuality = DayQuality.BONNE,
                difficultyCauses = listOf(DifficultyCause.STRESS),
                isEmotionallyDifficultDay = true
            ),
            contextState = ContextSnapshot(physicalActivity = PhysicalActivity.REPOS)
        )

        assertEquals(
            setOf(
                JournalTag.Zone(PainZone.BASSIN),
                JournalTag.Zone(PainZone.LOMBAIRES),
                JournalTag.Digestif,
                JournalTag.Quality(DayQuality.BONNE),
                JournalTag.Cause(DifficultyCause.STRESS),
                JournalTag.EmotionallementDifficile,
                JournalTag.Activity(PhysicalActivity.REPOS)
            ),
            snapshot.toJournalTags()
        )
    }
}
