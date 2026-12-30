package com.audreyRetournayDiet.femSante.data.report

import com.audreyRetournayDiet.femSante.cycle.CycleProfile
import com.audreyRetournayDiet.femSante.room.type.PainZone

/**
 * Récap médical **partagé Android / iOS** : agrégation et mise en forme du texte, sans dépendance
 * à Room, à `java.time` ni à une plateforme. Chaque plateforme lit ses données, les convertit en
 * [ReportDayInput] / [ReportCycleDayInput], puis dessine le [ReportDocument] dans son PDF.
 *
 * **Dates** : comme pour le cycle, un jour est un entier « jours depuis le 1er janvier 1970 »
 * (`LocalDate.toEpochDay()` côté Android, calendrier grégorien en UTC côté iOS).
 */

/** Période couverte par le récap (à partir d'aujourd'hui, en arrière). */
enum class ReportPeriod(val months: Int) {
    ONE_MONTH(1),
    THREE_MONTHS(3),
    SIX_MONTHS(6)
}

/** Niveau de détail du PDF. */
enum class ReportFormat {
    /** Synthèse uniquement (agrégats). */
    SUMMARY_ONLY,

    /** Synthèse + journal chronologique jour par jour. */
    SUMMARY_AND_JOURNAL
}

/** Mesures corporelles d'une journée (`null` = non saisie). */
data class ReportMeasures(
    val weightKg: Double? = null,
    val waistCm: Double? = null,
    val hipsCm: Double? = null,
    val thighsCm: Double? = null,
    val chestCm: Double? = null,
    val armsCm: Double? = null
)

/** Une journée du journal, déjà lue en base par la plateforme. */
data class ReportDayInput(
    val epochDay: Long,
    val painLevel: Int? = null,
    val zones: List<PainZone> = emptyList(),
    val nausea: Boolean = false,
    val constipation: Boolean = false,
    val diarrhea: Boolean = false,
    /** Type de selles de Bristol (1 à 7), ou `null` si non renseigné. */
    val bristolType: Int? = null,
    val medicationTaken: Boolean = false,
    val notes: String? = null,
    val bedTimeMinutes: Int? = null,
    val wakeTimeMinutes: Int? = null,
    val measures: ReportMeasures? = null
)

/** Un jour du suivi de cycle. */
data class ReportCycleDayInput(val epochDay: Long, val isPeriod: Boolean)

enum class MeasurementMetric { WEIGHT, WAIST, HIPS, THIGHS, CHEST, ARMS }

/**
 * Récap médical **agrégé localement** du suivi (journal + cycle) sur une période. Purement factuel
 * (ce que l'utilisatrice a saisi), sans interprétation. Jamais envoyé à un serveur.
 */
data class MedicalReport(
    val fromDay: Long,
    val toDay: Long,
    val cycle: CycleSummary,
    val symptoms: SymptomSummary,
    val sleep: SleepSummary,
    val measurements: MeasurementSummary,
    /** Journal chronologique (jours saisis uniquement), le plus récent en dernier. */
    val days: List<DayLine>
)

data class CycleSummary(
    val profile: CycleProfile,
    /** Longueur moyenne réelle des cycles si ≥ 2 débuts de règles, sinon `null`. */
    val averageCycleLength: Int?,
    val periodDaysCount: Int,
    val periodStartsCount: Int
)

data class SymptomSummary(
    val loggedDaysCount: Int,
    val averagePain: Double?,
    val maxPain: Int?,
    /** Zones de douleur les plus fréquentes, décroissant (zone → nombre de jours). */
    val topPainZones: List<Pair<PainZone, Int>>,
    val nauseaDaysCount: Int,
    val medicationDaysCount: Int,
    val constipationDaysCount: Int,
    val diarrheaDaysCount: Int
)

/** Une ligne du journal chronologique (un jour ayant au moins une saisie journal ou cycle). */
data class DayLine(
    val epochDay: Long,
    val painLevel: Int?,
    val zones: List<PainZone>,
    val nausea: Boolean,
    val isPeriod: Boolean,
    val notes: String?,
    /** Transit du jour (constipation / diarrhée et type de selles), `null` si rien à signaler. */
    val transit: String?,
    /** Durée de sommeil du jour en minutes, si coucher + réveil renseignés. */
    val sleepDurationMinutes: Int?
)

data class SleepSummary(
    val loggedNights: Int,
    /** Durée moyenne en minutes, ou `null` si aucune nuit renseignée. */
    val averageDurationMinutes: Int?
)

/** Évolution des mesures : pour chaque mesure saisie, valeur de début et de fin sur la période. */
data class MeasurementSummary(val trends: List<MetricTrend>)

data class MetricTrend(
    val metric: MeasurementMetric,
    val firstDay: Long,
    val firstValue: Double,
    val lastDay: Long,
    val lastValue: Double,
    /** Tous les points chronologiques (pour tracer la courbe). */
    val points: List<MeasurePoint>
)

data class MeasurePoint(val epochDay: Long, val value: Double)
