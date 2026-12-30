package com.audreyRetournayDiet.femSante.data.report

import com.audreyRetournayDiet.femSante.cycle.CycleProfile
import com.audreyRetournayDiet.femSante.room.type.PainZone
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNull
import kotlin.test.assertTrue

/**
 * Récap médical partagé. Les 7 premiers tests reprennent `MedicalReportBuilderTest` (Android) : mêmes
 * scénarios, mêmes assertions. Seule la représentation des dates change (jours depuis 1970).
 */
class MedicalReportTest {

    private val d1 = MedicalReportText.epochDay(2024, 6, 1)

    private fun day(
        offset: Long, pain: Int? = 5, zones: List<PainZone> = emptyList(), nausea: Boolean = false,
        notes: String? = null, bed: Int? = null, wake: Int? = null, measures: ReportMeasures? = null,
        constipation: Boolean = false, diarrhea: Boolean = false, bristol: Int? = null, medication: Boolean = false
    ) = ReportDayInput(
        d1 + offset, pain, zones, nausea, constipation, diarrhea, bristol, medication, notes, bed, wake, measures
    )

    private fun build(
        entries: List<ReportDayInput> = emptyList(), cycle: List<ReportCycleDayInput> = emptyList(),
        profile: CycleProfile = CycleProfile.REGULIER
    ) = MedicalReportBuilder.build(d1, d1 + 40, entries, cycle, profile)

    // --- Agrégation (cas Android) ---

    @Test fun transit_compte_les_jours_et_detaille_chaque_journee() {
        val report = build(listOf(
            day(0, constipation = true),
            day(1, diarrhea = true, bristol = 7),
            day(2, constipation = true, bristol = 2),
            day(3)
        ))
        assertEquals(2, report.symptoms.constipationDaysCount)
        assertEquals(1, report.symptoms.diarrheaDaysCount)
        assertEquals("constipation", report.days[0].transit)
        assertEquals("diarrhée (type 7 : liquide, sans morceaux solides)", report.days[1].transit)
        assertEquals("constipation (type 2 : en forme de saucisse, grumeleuse)", report.days[2].transit)
        assertNull(report.days[3].transit)
    }

    @Test fun synthese_symptomes_correcte() {
        val report = build(listOf(
            day(0, pain = 6, zones = listOf(PainZone.BASSIN), nausea = true, notes = "jour difficile"),
            day(3, pain = 2, zones = listOf(PainZone.BASSIN, PainZone.LOMBAIRES))
        ))
        assertEquals(2, report.symptoms.loggedDaysCount)
        assertEquals(4.0, report.symptoms.averagePain!!, 0.001)
        assertEquals(6, report.symptoms.maxPain)
        assertEquals(1, report.symptoms.nauseaDaysCount)
        assertEquals(PainZone.BASSIN to 2, report.symptoms.topPainZones.first())
    }

    @Test fun deux_debuts_de_regles_donnent_une_longueur_moyenne() {
        val report = build(cycle = listOf(ReportCycleDayInput(d1, true), ReportCycleDayInput(d1 + 28, true)))
        assertEquals(CycleProfile.REGULIER, report.cycle.profile)
        assertEquals(2, report.cycle.periodDaysCount)
        assertEquals(2, report.cycle.periodStartsCount)
        assertEquals(28, report.cycle.averageCycleLength)
    }

    @Test fun un_seul_debut_de_regles_ne_donne_pas_de_moyenne() {
        val report = build(cycle = listOf(ReportCycleDayInput(d1, true)), profile = CycleProfile.IRREGULIER)
        assertNull(report.cycle.averageCycleLength)
        assertEquals(1, report.cycle.periodStartsCount)
    }

    @Test fun sommeil_nuits_renseignees_et_duree_moyenne() {
        val report = build(listOf(
            day(0, bed = 23 * 60, wake = 7 * 60), // 8 h
            day(1, bed = 0, wake = 6 * 60),       // 6 h
            day(2)                                // non renseigné
        ))
        assertEquals(2, report.sleep.loggedNights)
        assertEquals(420, report.sleep.averageDurationMinutes)
    }

    @Test fun evolution_des_mesures_premiere_et_derniere_valeur() {
        val report = build(listOf(
            day(0, measures = ReportMeasures(weightKg = 62.0, waistCm = 70.0)),
            day(10, measures = ReportMeasures(weightKg = 60.0))
        ))
        val weight = report.measurements.trends.first { it.metric == MeasurementMetric.WEIGHT }
        assertEquals(62.0, weight.firstValue, 0.001)
        assertEquals(d1, weight.firstDay)
        assertEquals(60.0, weight.lastValue, 0.001)
        assertEquals(d1 + 10, weight.lastDay)
        val waist = report.measurements.trends.first { it.metric == MeasurementMetric.WAIST }
        assertEquals(70.0, waist.firstValue, 0.001)
        assertEquals(70.0, waist.lastValue, 0.001)
    }

    @Test fun le_journal_chronologique_fusionne_journal_et_cycle() {
        val report = build(
            listOf(day(0, pain = 5, zones = listOf(PainZone.TETE), notes = "note")),
            listOf(ReportCycleDayInput(d1, true), ReportCycleDayInput(d1 + 2, false))
        )
        assertEquals(2, report.days.size)
        val first = report.days.first { it.epochDay == d1 }
        assertEquals(5, first.painLevel)
        assertEquals(listOf(PainZone.TETE), first.zones)
        assertTrue(first.isPeriod)
        assertEquals("note", first.notes)
    }

    // --- Cas ajoutés ---

    @Test fun periode_vide_donne_des_agregats_vides() {
        val report = build()
        assertEquals(0, report.symptoms.loggedDaysCount)
        assertNull(report.symptoms.averagePain)
        assertNull(report.symptoms.maxPain)
        assertNull(report.sleep.averageDurationMinutes)
        assertTrue(report.measurements.trends.isEmpty())
        assertTrue(report.days.isEmpty())
    }

    @Test fun des_regles_sur_plusieurs_jours_ne_comptent_qu_un_debut() {
        val report = build(cycle = (0L..4L).map { ReportCycleDayInput(d1 + it, true) } + ReportCycleDayInput(d1 + 28, true))
        assertEquals(6, report.cycle.periodDaysCount)
        assertEquals(2, report.cycle.periodStartsCount)
    }

    @Test fun la_longueur_moyenne_est_tronquee_comme_sur_android() {
        // Cycles de 28 et 29 jours : 28,5 -> 28.
        val report = build(cycle = listOf(d1, d1 + 28, d1 + 57).map { ReportCycleDayInput(it, true) })
        assertEquals(28, report.cycle.averageCycleLength)
    }

    @Test fun le_sommeil_gere_le_passage_de_minuit_et_l_egalite() {
        assertEquals(480, MedicalReportBuilder.sleepMinutes(23 * 60, 7 * 60))
        assertEquals(24 * 60, MedicalReportBuilder.sleepMinutes(7 * 60, 7 * 60))
        assertNull(MedicalReportBuilder.sleepMinutes(null, 7 * 60))
        assertNull(MedicalReportBuilder.sleepMinutes(23 * 60, null))
    }

    @Test fun les_zones_sont_triees_de_la_plus_frequente_a_la_moins_frequente() {
        val report = build(listOf(
            day(0, zones = listOf(PainZone.TETE)),
            day(1, zones = listOf(PainZone.BASSIN, PainZone.TETE)),
            day(2, zones = listOf(PainZone.TETE, PainZone.BASSIN, PainZone.ABDOMEN))
        ))
        assertEquals(listOf(PainZone.TETE to 3, PainZone.BASSIN to 2, PainZone.ABDOMEN to 1), report.symptoms.topPainZones)
    }

    @Test fun le_type_de_selles_incoherent_n_est_pas_affiche() {
        assertEquals("constipation", MedicalReportText.transit(true, false, 6))
        assertEquals("diarrhée", MedicalReportText.transit(false, true, 2))
        assertEquals("constipation (type 1 : petites boules dures et séparées) · diarrhée (type 5 : morceaux mous aux bords nets)",
            listOfNotNull(MedicalReportText.transit(true, false, 1), MedicalReportText.transit(false, true, 5)).joinToString(" · "))
        assertNull(MedicalReportText.transit(false, false, 3))
        assertEquals("constipation", MedicalReportText.transit(true, false, 4), "le type 4 n'a pas de libelle")
    }

    @Test fun une_note_blanche_est_ignoree() {
        assertNull(build(listOf(day(0, notes = "   "))).days[0].notes)
    }

    // --- Textes et formats ---

    @Test fun nombres_comme_android() {
        assertEquals("60", MedicalReportText.number(60.0))
        assertEquals("60,5", MedicalReportText.number(60.5))
        assertEquals("60,0", MedicalReportText.number(60.04))
        assertEquals("1,5", MedicalReportText.number(1.5))
        assertEquals("4,0/10", MedicalReportText.averagePain(4.0))
        assertEquals("4,3/10", MedicalReportText.averagePain(4.25))
    }

    @Test fun durees_et_variations() {
        assertEquals("7 h 05", MedicalReportText.duration(425))
        assertEquals("8 h 00", MedicalReportText.duration(480))
        assertEquals("stable", MedicalReportText.delta(0.0, "kg"))
        assertEquals("+2 kg", MedicalReportText.delta(2.0, "kg"))
        assertEquals("-1,5 cm", MedicalReportText.delta(-1.5, "cm"))
    }

    @Test fun dates_et_jours_de_la_semaine() {
        assertEquals(19723L, MedicalReportText.epochDay(2024, 1, 1))
        assertEquals(0L, MedicalReportText.epochDay(1970, 1, 1))
        assertEquals(Triple(2024, 2, 29), MedicalReportText.civil(MedicalReportText.epochDay(2024, 2, 29)))
        assertEquals(Triple(1969, 12, 31), MedicalReportText.civil(-1))
        assertEquals("01/06/2024", MedicalReportText.date(d1))
        assertEquals("sam. 01/06", MedicalReportText.dayLabel(d1)) // le 1er juin 2024 était un samedi
        assertEquals("lun. 01/01", MedicalReportText.dayLabel(19723)) // le 1er janvier 2024 : un lundi
        assertEquals("jeu. 01/01", MedicalReportText.dayLabel(0))
    }

    @Test fun debut_de_periode_comme_minusMonths() {
        val fin = MedicalReportText.epochDay(2024, 5, 31)
        assertEquals(MedicalReportText.epochDay(2024, 4, 30), MedicalReportText.periodStart(fin, 1)) // 30 avril : jour borné
        assertEquals(MedicalReportText.epochDay(2024, 2, 29), MedicalReportText.periodStart(fin, 3))
        assertEquals(MedicalReportText.epochDay(2023, 11, 30), MedicalReportText.periodStart(fin, 6))
        assertEquals(MedicalReportText.epochDay(2023, 12, 25), MedicalReportText.periodStart(MedicalReportText.epochDay(2024, 1, 25), 1))
    }

    @Test fun document_synthese_sans_journal() {
        val report = build(listOf(day(0, pain = 6, zones = listOf(PainZone.BASSIN), medication = true)))
        val doc = MedicalReportFormatter.format(report, ReportFormat.SUMMARY_ONLY, d1 + 40)
        assertEquals("Récap de suivi", doc.title)
        assertEquals("Période du 01/06/2024 au 11/07/2024", doc.periodLine)
        assertEquals("Généré le 11/07/2024", doc.generatedLine)
        assertEquals(listOf("Cycle", "Symptômes", "Sommeil", "Mesures (évolution)"), doc.sections.map { it.title })
        assertNull(doc.journal)
        val symptoms = doc.sections[1].fields.associate { it.label to it.value }
        assertEquals("6,0/10", symptoms["Douleur moyenne"])
        assertEquals("Bassin (1 j)", symptoms["Zones les plus fréquentes"])
        assertEquals("1", symptoms["Jours avec prise de médicament"])
        assertEquals("non calculable (moins de 2 débuts)", doc.sections[0].fields.last().value)
        assertEquals("aucune mesure sur la période", doc.sections[3].fields.single().value)
    }

    @Test fun document_avec_journal_et_mesures() {
        val report = build(listOf(
            day(0, pain = 5, zones = listOf(PainZone.TETE, PainZone.BASSIN), nausea = true, bed = 23 * 60, wake = 7 * 60,
                notes = "migraine", constipation = true, measures = ReportMeasures(weightKg = 62.0)),
            day(7, measures = ReportMeasures(weightKg = 61.0)),
            day(14, measures = ReportMeasures(weightKg = 60.5))
        ), listOf(ReportCycleDayInput(d1, true)))
        val doc = MedicalReportFormatter.format(report, ReportFormat.SUMMARY_AND_JOURNAL, d1)
        val poids = doc.sections[3].fields.single()
        assertEquals("Poids", poids.label)
        assertEquals("62 kg (01/06/2024) → 60,5 kg (15/06/2024), -1,5 kg", poids.value)
        assertEquals(listOf(62.0, 61.0, 60.5), poids.chartPoints, "courbe a partir de 3 points")
        val journal = doc.journal!!
        assertNull(journal.emptyText)
        assertEquals("sam. 01/06 — douleur 5/10 · Tête, Bassin · règles · nausées · sommeil 8 h 00", journal.days[0].headline)
        assertEquals(listOf("Transit : constipation", "Notes : migraine"), journal.days[0].details)
        assertEquals("sam. 08/06 — douleur 5/10", journal.days[1].headline)
        assertTrue(journal.days[1].details.isEmpty())
    }

    @Test fun deux_mesures_seulement_ne_tracent_pas_de_courbe() {
        val report = build(listOf(
            day(0, measures = ReportMeasures(weightKg = 62.0)), day(7, measures = ReportMeasures(weightKg = 61.0))
        ))
        val poids = MedicalReportFormatter.format(report, ReportFormat.SUMMARY_ONLY, d1).sections[3].fields.single()
        assertTrue(poids.chartPoints.isEmpty())
    }

    @Test fun journal_vide_affiche_le_message() {
        val journal = MedicalReportFormatter.format(build(), ReportFormat.SUMMARY_AND_JOURNAL, d1).journal!!
        assertEquals("Aucune saisie sur la période.", journal.emptyText)
        assertTrue(journal.days.isEmpty())
    }

    @Test fun un_jour_sans_detail_s_affiche_avec_un_tiret() {
        val journal = MedicalReportFormatter.format(
            build(listOf(day(0, pain = null))), ReportFormat.SUMMARY_AND_JOURNAL, d1
        ).journal!!
        assertEquals("sam. 01/06 — —", journal.days[0].headline)
    }
}
