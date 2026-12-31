package com.audreyRetournayDiet.femSante.data.report

import com.audreyRetournayDiet.femSante.room.dto.DailyEntryFull
import com.audreyRetournayDiet.femSante.room.entity.BodyMeasurementEntity
import com.audreyRetournayDiet.femSante.room.entity.CycleDayEntity
import com.audreyRetournayDiet.femSante.room.type.BristolType
import java.time.Instant
import java.time.ZoneId

/**
 * Convertit les lignes Room vers les entrées du récap partagé (`:shared`). Seul endroit où le
 * récap dépend de la base : `:shared` calcule et rédige, sans connaître Room.
 *
 * Room stocke un jour en millisecondes (minuit local) ; `:shared` attend un nombre de jours
 * depuis le 1er janvier 1970, d'où la conversion avec le fuseau du téléphone.
 */
object MedicalReportMapper {

    fun toDayInput(entry: DailyEntryFull, zone: ZoneId = ZoneId.systemDefault()): ReportDayInput {
        val general = entry.generalState
        val symptoms = entry.symptomsState
        return ReportDayInput(
            epochDay = epochDay(entry.dailyEntry.date, zone),
            painLevel = general?.painLevel,
            zones = symptoms?.localizedPains ?: emptyList(),
            nausea = symptoms?.hasNausea == true,
            constipation = symptoms?.hasConstipation == true,
            diarrhea = symptoms?.hasDiarrhea == true,
            bristolType = symptoms?.bristolType?.toScaleNumber(),
            medicationTaken = entry.contextState?.medecineTaken == true,
            notes = symptoms?.others,
            bedTimeMinutes = general?.bedTimeMinutes,
            wakeTimeMinutes = general?.wakeTimeMinutes,
            measures = entry.measurement?.toReportMeasures()
        )
    }

    fun toCycleDayInput(day: CycleDayEntity, zone: ZoneId = ZoneId.systemDefault()) =
        ReportCycleDayInput(epochDay = epochDay(day.date, zone), isPeriod = day.isPeriod)

    private fun epochDay(timestamp: Long, zone: ZoneId): Long =
        Instant.ofEpochMilli(timestamp).atZone(zone).toLocalDate().toEpochDay()

    /** Numéro 1 à 7 sur l'échelle de Bristol, ou `null` si non renseigné. */
    private fun BristolType.toScaleNumber(): Int? =
        if (this == BristolType.NON_RENSEIGNE) null else ordinal + 1

    private fun BodyMeasurementEntity.toReportMeasures() = ReportMeasures(
        weightKg = weightKg,
        waistCm = waistCm,
        hipsCm = hipsCm,
        thighsCm = thighsCm,
        chestCm = chestCm,
        armsCm = armsCm
    )
}
