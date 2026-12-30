package com.audreyRetournayDiet.femSante.data.report

import com.audreyRetournayDiet.femSante.cycle.CycleProfile

/**
 * Construit un [MedicalReport] à partir des données brutes d'une période (déjà lues par la
 * plateforme). Logique **pure** : aucun accès base, aucune date système.
 */
object MedicalReportBuilder {

    fun build(
        fromDay: Long,
        toDay: Long,
        entries: List<ReportDayInput>,
        cycleDays: List<ReportCycleDayInput>,
        profile: CycleProfile
    ): MedicalReport {
        val journalByDay = entries.associateBy { it.epochDay }
        val cycleByDay = cycleDays.associateBy { it.epochDay }

        val pains = entries.mapNotNull { it.painLevel }
        val zoneCounts = entries
            .flatMap { it.zones }
            .groupingBy { it }.eachCount()
            .entries.sortedByDescending { it.value }
            .map { it.key to it.value }

        val symptoms = SymptomSummary(
            loggedDaysCount = entries.size,
            averagePain = pains.average().takeIf { pains.isNotEmpty() },
            maxPain = pains.maxOrNull(),
            topPainZones = zoneCounts,
            nauseaDaysCount = entries.count { it.nausea },
            medicationDaysCount = entries.count { it.medicationTaken },
            constipationDaysCount = entries.count { it.constipation },
            diarrheaDaysCount = entries.count { it.diarrhea }
        )

        val periodDays = cycleDays.filter { it.isPeriod }.map { it.epochDay }.toSortedSet()
        val periodStarts = periodDays.filter { it - 1 !in periodDays }.sorted()
        val averageCycleLength = if (periodStarts.size >= 2) {
            periodStarts.zipWithNext { a, b -> (b - a).toInt() }.average().toInt()
        } else null

        val cycle = CycleSummary(
            profile = profile,
            averageCycleLength = averageCycleLength,
            periodDaysCount = periodDays.size,
            periodStartsCount = periodStarts.size
        )

        val sleepDurations = entries.mapNotNull { sleepMinutes(it.bedTimeMinutes, it.wakeTimeMinutes) }
        val sleep = SleepSummary(
            loggedNights = sleepDurations.size,
            averageDurationMinutes = if (sleepDurations.isEmpty()) null else sleepDurations.average().toInt()
        )

        val trends = MeasurementMetric.entries.mapNotNull { metric ->
            val samples = entries
                .mapNotNull { e -> metricValue(e.measures, metric)?.let { e.epochDay to it } }
                .sortedBy { it.first }
            if (samples.isEmpty()) null
            else MetricTrend(
                metric = metric,
                firstDay = samples.first().first,
                firstValue = samples.first().second,
                lastDay = samples.last().first,
                lastValue = samples.last().second,
                points = samples.map { MeasurePoint(it.first, it.second) }
            )
        }

        // Journal chronologique : union des jours saisis en journal ou en cycle.
        val days = (journalByDay.keys + cycleByDay.keys).toSortedSet().map { day ->
            val entry = journalByDay[day]
            DayLine(
                epochDay = day,
                painLevel = entry?.painLevel,
                zones = entry?.zones ?: emptyList(),
                nausea = entry?.nausea == true,
                isPeriod = cycleByDay[day]?.isPeriod == true,
                notes = entry?.notes?.takeIf { it.isNotBlank() },
                transit = entry?.let { MedicalReportText.transit(it.constipation, it.diarrhea, it.bristolType) },
                sleepDurationMinutes = sleepMinutes(entry?.bedTimeMinutes, entry?.wakeTimeMinutes)
            )
        }

        return MedicalReport(
            fromDay = fromDay, toDay = toDay, cycle = cycle, symptoms = symptoms,
            sleep = sleep, measurements = MeasurementSummary(trends), days = days
        )
    }

    /** Durée de sommeil en minutes (gère le passage de minuit), ou `null` si incomplet. */
    fun sleepMinutes(bed: Int?, wake: Int?): Int? {
        if (bed == null || wake == null) return null
        var minutes = wake - bed
        if (minutes <= 0) minutes += 24 * 60
        return minutes
    }

    private fun metricValue(m: ReportMeasures?, metric: MeasurementMetric): Double? = when (metric) {
        MeasurementMetric.WEIGHT -> m?.weightKg
        MeasurementMetric.WAIST -> m?.waistCm
        MeasurementMetric.HIPS -> m?.hipsCm
        MeasurementMetric.THIGHS -> m?.thighsCm
        MeasurementMetric.CHEST -> m?.chestCm
        MeasurementMetric.ARMS -> m?.armsCm
    }
}
