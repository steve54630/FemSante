package com.audreyRetournayDiet.femSante.data.report

import com.audreyRetournayDiet.femSante.room.dto.DailyEntryFull
import com.audreyRetournayDiet.femSante.room.entity.BodyMeasurementEntity
import com.audreyRetournayDiet.femSante.room.entity.CycleDayEntity
import com.audreyRetournayDiet.femSante.room.entity.DailyEntryEntity
import com.audreyRetournayDiet.femSante.room.entity.GeneralStateEntity
import com.audreyRetournayDiet.femSante.room.entity.SymptomStateEntity
import com.audreyRetournayDiet.femSante.room.type.BristolType
import com.audreyRetournayDiet.femSante.room.type.PainZone
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test
import java.time.LocalDate
import java.time.ZoneId

/** Conversion Room → entrées du récap partagé. L'agrégation et les textes sont testés dans `:shared`. */
class MedicalReportMapperTest {

    private val zone = ZoneId.of("Europe/Paris")
    private val day = LocalDate.of(2024, 3, 31) // jour du passage à l'heure d'été

    private fun ts(date: LocalDate): Long = date.atStartOfDay(zone).toInstant().toEpochMilli()

    private fun entry(
        symptoms: SymptomStateEntity? = null,
        general: GeneralStateEntity? = null,
        measurement: BodyMeasurementEntity? = null
    ) = DailyEntryFull(
        dailyEntry = DailyEntryEntity(userId = "u1", date = ts(day)),
        generalState = general,
        psychologicalState = null,
        symptomsState = symptoms,
        contextState = null,
        measurement = measurement
    )

    @Test
    fun `une journee complete est recopiee champ par champ`() {
        val input = MedicalReportMapper.toDayInput(
            entry(
                symptoms = SymptomStateEntity(
                    entryId = 0L, localizedPains = listOf(PainZone.BASSIN), hasNausea = true,
                    others = "jour difficile", hasDiarrhea = true, bristolType = BristolType.TYPE_7
                ),
                general = GeneralStateEntity(entryId = 0L, painLevel = 6, bedTimeMinutes = 1380, wakeTimeMinutes = 420),
                measurement = BodyMeasurementEntity(entryId = 0L, weightKg = 62.5, waistCm = 70.0)
            ),
            zone
        )

        assertEquals(day.toEpochDay(), input.epochDay)
        assertEquals(6, input.painLevel)
        assertEquals(listOf(PainZone.BASSIN), input.zones)
        assertEquals(true, input.nausea)
        assertEquals(true, input.diarrhea)
        assertEquals(false, input.constipation)
        assertEquals(7, input.bristolType)
        assertEquals("jour difficile", input.notes)
        assertEquals(1380, input.bedTimeMinutes)
        assertEquals(420, input.wakeTimeMinutes)
        assertEquals(ReportMeasures(weightKg = 62.5, waistCm = 70.0), input.measures)
    }

    @Test
    fun `une journee sans sous-etats reste vide`() {
        val input = MedicalReportMapper.toDayInput(entry(), zone)

        assertNull(input.painLevel)
        assertNull(input.bristolType)
        assertNull(input.measures)
        assertEquals(emptyList<PainZone>(), input.zones)
        assertEquals(false, input.medicationTaken)
    }

    @Test
    fun `un type de selles non renseigne devient null`() {
        val input = MedicalReportMapper.toDayInput(
            entry(symptoms = SymptomStateEntity(entryId = 0L, hasConstipation = true)), zone
        )

        assertNull(input.bristolType)
    }

    @Test
    fun `un jour de cycle garde sa date locale`() {
        val input = MedicalReportMapper.toCycleDayInput(
            CycleDayEntity(userId = "u1", date = ts(day), isPeriod = true), zone
        )

        assertEquals(ReportCycleDayInput(day.toEpochDay(), isPeriod = true), input)
    }
}
