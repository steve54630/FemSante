package com.audreyRetournayDiet.femSante.data.report

/**
 * Le contenu textuel du PDF, prêt à dessiner : chaque plateforme n'a plus qu'à le mettre en page
 * (polices, pagination). Les chiffres et les phrases viennent donc tous d'ici.
 */
data class ReportDocument(
    val title: String,
    /** « Période du 03/03/2024 au 03/06/2024 ». */
    val periodLine: String,
    /** « Généré le 03/06/2024 ». */
    val generatedLine: String,
    val sections: List<ReportSection>,
    /** Présent seulement avec le journal jour par jour. */
    val journal: ReportJournal?,
    /** Signature du pied de page. */
    val footer: String
)

/** Un titre et des couples libellé → valeur ; [chartPoints] = courbe à tracer sous un champ de mesure. */
data class ReportSection(val title: String, val fields: List<ReportField>)

data class ReportField(
    val label: String,
    val value: String,
    /** Valeurs chronologiques de la mesure, si une courbe doit suivre (3 points ou plus). */
    val chartPoints: List<Double> = emptyList()
)

data class ReportJournal(
    val title: String,
    /** « Aucune saisie sur la période. » quand [days] est vide, sinon `null`. */
    val emptyText: String?,
    val days: List<ReportJournalDay>
)

data class ReportJournalDay(
    /** « lun. 03/06 — douleur 5/10 · Tête · règles ». */
    val headline: String,
    /** Lignes de détail indentées : transit, puis notes. */
    val details: List<String>
)

object MedicalReportFormatter {

    fun format(report: MedicalReport, format: ReportFormat, todayEpochDay: Long): ReportDocument =
        ReportDocument(
            title = "Récap de suivi",
            periodLine = "Période du ${MedicalReportText.date(report.fromDay)} au ${MedicalReportText.date(report.toDay)}",
            generatedLine = "Généré le ${MedicalReportText.date(todayEpochDay)}",
            sections = listOf(
                cycleSection(report.cycle),
                symptomsSection(report.symptoms),
                sleepSection(report.sleep),
                measuresSection(report.measurements)
            ),
            journal = if (format == ReportFormat.SUMMARY_AND_JOURNAL) journal(report.days) else null,
            footer = "Généré par FemSanté"
        )

    private fun cycleSection(c: CycleSummary) = ReportSection(
        "Cycle",
        listOf(
            ReportField("Profil déclaré", MedicalReportText.cycleProfile(c.profile)),
            ReportField("Jours de règles enregistrés", c.periodDaysCount.toString()),
            ReportField("Débuts de règles", c.periodStartsCount.toString()),
            ReportField(
                "Longueur moyenne du cycle",
                c.averageCycleLength?.let { "$it jours" } ?: "non calculable (moins de 2 débuts)"
            )
        )
    )

    private fun symptomsSection(s: SymptomSummary) = ReportSection(
        "Symptômes",
        listOf(
            ReportField("Jours de journal renseignés", s.loggedDaysCount.toString()),
            ReportField("Douleur moyenne", s.averagePain?.let { MedicalReportText.averagePain(it) } ?: "—"),
            ReportField("Douleur maximale", s.maxPain?.let { "$it/10" } ?: "—"),
            ReportField(
                "Zones les plus fréquentes",
                if (s.topPainZones.isEmpty()) "—"
                else s.topPainZones.joinToString(", ") { (zone, n) -> "${MedicalReportText.painZone(zone)} ($n j)" }
            ),
            ReportField("Jours avec nausées", s.nauseaDaysCount.toString()),
            ReportField("Jours avec constipation", s.constipationDaysCount.toString()),
            ReportField("Jours avec diarrhée", s.diarrheaDaysCount.toString()),
            ReportField("Jours avec prise de médicament", s.medicationDaysCount.toString())
        )
    )

    private fun sleepSection(s: SleepSummary) = ReportSection(
        "Sommeil",
        listOf(
            ReportField("Nuits renseignées", s.loggedNights.toString()),
            ReportField("Durée moyenne de sommeil", s.averageDurationMinutes?.let { MedicalReportText.duration(it) } ?: "—")
        )
    )

    private fun measuresSection(m: MeasurementSummary): ReportSection {
        val fields = if (m.trends.isEmpty()) {
            listOf(ReportField("Mesures", "aucune mesure sur la période"))
        } else m.trends.map { t ->
            val unit = MedicalReportText.metricUnit(t.metric)
            val value = "${MedicalReportText.number(t.firstValue)} $unit (${MedicalReportText.date(t.firstDay)}) → " +
                "${MedicalReportText.number(t.lastValue)} $unit (${MedicalReportText.date(t.lastDay)}), " +
                MedicalReportText.delta(t.lastValue - t.firstValue, unit)
            // Une courbe n'a de sens qu'à partir de 3 points (2 points = segment droit).
            ReportField(
                MedicalReportText.metricLabel(t.metric), value,
                chartPoints = if (t.points.size >= 3) t.points.map { it.value } else emptyList()
            )
        }
        return ReportSection("Mesures (évolution)", fields)
    }

    private fun journal(days: List<DayLine>) = ReportJournal(
        title = "Journal jour par jour",
        emptyText = if (days.isEmpty()) "Aucune saisie sur la période." else null,
        days = days.map { day ->
            val parts = buildList {
                day.painLevel?.let { add("douleur $it/10") }
                if (day.zones.isNotEmpty()) add(day.zones.joinToString(", ") { MedicalReportText.painZone(it) })
                if (day.isPeriod) add("règles")
                if (day.nausea) add("nausées")
                day.sleepDurationMinutes?.let { add("sommeil ${MedicalReportText.duration(it)}") }
            }
            ReportJournalDay(
                headline = "${MedicalReportText.dayLabel(day.epochDay)} — ${if (parts.isEmpty()) "—" else parts.joinToString(" · ")}",
                details = listOfNotNull(
                    day.transit?.let { "Transit : $it" },
                    day.notes?.let { "Notes : $it" }
                )
            )
        }
    )
}
