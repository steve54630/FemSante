package com.audreyRetournayDiet.femSante.data.report

import com.audreyRetournayDiet.femSante.cycle.CycleProfile
import com.audreyRetournayDiet.femSante.room.type.PainZone
import kotlin.math.abs
import kotlin.math.floor

/**
 * Tous les textes et formats du récap (libellés français, nombres, durées, dates) : un seul endroit,
 * donc le même PDF sur Android et sur iOS. Pas de `String.format` ni de `java.time` (code commun).
 */
object MedicalReportText {

    // --- Libellés ---

    fun cycleProfile(profile: CycleProfile): String = when (profile) {
        CycleProfile.REGULIER -> "Réguliers"
        CycleProfile.IRREGULIER -> "Irréguliers"
        CycleProfile.ABSENT_OU_PILULE -> "Absents ou sous pilule"
    }

    fun painZone(zone: PainZone): String = when (zone) {
        PainZone.BASSIN -> "Bassin"
        PainZone.LOMBAIRES -> "Lombaires"
        PainZone.SEINS -> "Seins"
        PainZone.TETE -> "Tête"
        PainZone.ABDOMEN -> "Abdomen"
        PainZone.BRAS -> "Bras"
        PainZone.CUISSES -> "Cuisses"
        PainZone.HAUT_DOS -> "Haut du dos"
        PainZone.JAMBES -> "Jambes"
        PainZone.AUTRE -> "Autre"
    }

    fun metricLabel(metric: MeasurementMetric): String = when (metric) {
        MeasurementMetric.WEIGHT -> "Poids"
        MeasurementMetric.WAIST -> "Tour de taille"
        MeasurementMetric.HIPS -> "Tour de hanches"
        MeasurementMetric.THIGHS -> "Tour de cuisses"
        MeasurementMetric.CHEST -> "Tour de poitrine"
        MeasurementMetric.ARMS -> "Tour de bras"
    }

    fun metricUnit(metric: MeasurementMetric): String =
        if (metric == MeasurementMetric.WEIGHT) "kg" else "cm"

    // --- Transit (échelle de Bristol) ---

    private val bristolLabels = mapOf(
        1 to "Petites boules dures et séparées",
        2 to "En forme de saucisse, grumeleuse",
        3 to "En forme de saucisse, avec des craquelures",
        5 to "Morceaux mous aux bords nets",
        6 to "Morceaux pâteux, bords irréguliers",
        7 to "Liquide, sans morceaux solides"
    )
    private val constipationTypes = listOf(1, 2, 3)
    private val diarrheaTypes = listOf(5, 6, 7)

    /**
     * « constipation (type 2 : en forme de saucisse, grumeleuse) », « diarrhée (type 7 : …) », ou `null`
     * si rien à signaler. Le type n'est affiché que s'il est cohérent avec le choix.
     */
    fun transit(hasConstipation: Boolean, hasDiarrhea: Boolean, bristolType: Int?): String? {
        fun detail(types: List<Int>): String {
            val type = bristolType?.takeIf { it in types } ?: return ""
            val label = bristolLabels[type]?.lowercase() ?: return ""
            return " (type $type : $label)"
        }
        val parts = buildList {
            if (hasConstipation) add("constipation" + detail(constipationTypes))
            if (hasDiarrhea) add("diarrhée" + detail(diarrheaTypes))
        }
        return parts.joinToString(" · ").ifEmpty { null }
    }

    // --- Nombres et durées ---

    /** Entier sans décimale, sinon une décimale avec la virgule (`%.1f`, France). */
    fun number(value: Double): String {
        if (value % 1.0 == 0.0) return value.toLong().toString()
        val tenths = floor(abs(value) * 10 + 0.5).toLong()
        return (if (value < 0) "-" else "") + "${tenths / 10},${tenths % 10}"
    }

    /** « 7,5/10 » (douleur moyenne). */
    fun averagePain(value: Double): String = number1(value) + "/10"

    /** Une décimale toujours (« 4,0 »), pour la douleur moyenne. */
    private fun number1(value: Double): String {
        val tenths = floor(abs(value) * 10 + 0.5).toLong()
        return (if (value < 0) "-" else "") + "${tenths / 10},${tenths % 10}"
    }

    /** « 7 h 05 ». */
    fun duration(minutes: Int): String = "${minutes / 60} h ${(minutes % 60).toString().padStart(2, '0')}"

    /** « +2 kg », « -3 cm » ou « stable ». */
    fun delta(delta: Double, unit: String): String {
        if (delta == 0.0) return "stable"
        return "${if (delta > 0) "+" else "-"}${number(abs(delta))} $unit"
    }

    // --- Dates (jours depuis 1970) ---

    /** Année, mois (1-12), jour (1-31) du calendrier grégorien. */
    fun civil(epochDay: Long): Triple<Int, Int, Int> {
        val z = epochDay + 719468
        val era = floorDiv(z, 146097)
        val doe = z - era * 146097
        val yoe = (doe - doe / 1460 + doe / 36524 - doe / 146096) / 365
        val doy = doe - (365 * yoe + yoe / 4 - yoe / 100)
        val mp = (5 * doy + 2) / 153
        val day = (doy - (153 * mp + 2) / 5 + 1).toInt()
        val month = (if (mp < 10) mp + 3 else mp - 9).toInt()
        val year = (yoe + era * 400 + if (month <= 2) 1 else 0).toInt()
        return Triple(year, month, day)
    }

    /** Jours depuis 1970 d'une date grégorienne (réciproque de [civil]). */
    fun epochDay(year: Int, month: Int, day: Int): Long {
        val y = (if (month <= 2) year - 1 else year).toLong()
        val era = floorDiv(y, 400)
        val yoe = y - era * 400
        val mp = (if (month > 2) month - 3 else month + 9).toLong()
        val doy = (153 * mp + 2) / 5 + day - 1
        val doe = yoe * 365 + yoe / 4 - yoe / 100 + doy
        return era * 146097 + doe - 719468
    }

    /** « 03/06/2024 ». */
    fun date(epochDay: Long): String {
        val (y, m, d) = civil(epochDay)
        return "${two(d)}/${two(m)}/$y"
    }

    private val weekdays = listOf("lun.", "mar.", "mer.", "jeu.", "ven.", "sam.", "dim.")

    /** « lun. 03/06 ». */
    fun dayLabel(epochDay: Long): String {
        val (_, m, d) = civil(epochDay)
        // Le 1er janvier 1970 était un jeudi (index 3 avec lundi = 0).
        val weekday = weekdays[floorMod(epochDay + 3, 7).toInt()]
        return "$weekday ${two(d)}/${two(m)}"
    }

    /** Premier jour d'une période de [months] mois finissant [toDay] (bornes incluses, comme Android). */
    fun periodStart(toDay: Long, months: Int): Long {
        val (y, m, d) = civil(toDay)
        val total = y * 12 + (m - 1) - months
        val ny = floorDiv(total.toLong(), 12).toInt()
        val nm = floorMod(total.toLong(), 12).toInt() + 1
        val last = daysInMonth(ny, nm)
        return epochDay(ny, nm, minOf(d, last))
    }

    private fun daysInMonth(year: Int, month: Int): Int = when (month) {
        1, 3, 5, 7, 8, 10, 12 -> 31
        4, 6, 9, 11 -> 30
        else -> if (year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)) 29 else 28
    }

    private fun two(n: Int) = n.toString().padStart(2, '0')
    private fun floorDiv(a: Long, b: Long): Long = if (a >= 0) a / b else -((-a + b - 1) / b)
    private fun floorMod(a: Long, b: Long): Long = a - floorDiv(a, b) * b
}
