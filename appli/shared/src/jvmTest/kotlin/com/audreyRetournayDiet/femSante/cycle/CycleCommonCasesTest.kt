package com.audreyRetournayDiet.femSante.cycle

import com.google.gson.Gson
import java.io.File
import java.time.LocalDate
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

/**
 * Cas communs Android / iOS : `testdata/cycle_cases.json`. Le même fichier est lu par les tests de
 * l'application iOS, qui appellent ce même code Kotlin compilé pour iOS. Une règle modifiée sans
 * mettre le fichier à jour fait échouer les deux côtés.
 */
class CycleCommonCasesTest {

    private class Fichier(val phases: List<CasPhase>, val previsions: List<CasPrevision>)
    private class CasPhase(
        val nom: String, val profil: String, val longueurCycle: Int, val longueurRegles: Int,
        val regles: List<String>, val cible: String, val phase: String
    )
    private class CasPrevision(
        val nom: String, val profil: String, val longueurCycle: Int, val longueurRegles: Int,
        val horizon: Int, val regles: List<String>, val prevues: List<String>
    )

    private val fichier: Fichier by lazy {
        Gson().fromJson(File("testdata/cycle_cases.json").readText(), Fichier::class.java)
    }

    private fun jour(iso: String): Long = LocalDate.parse(iso).toEpochDay()

    @Test
    fun le_fichier_contient_des_cas() {
        assertTrue(fichier.phases.size >= 20, "cas de phase")
        assertTrue(fichier.previsions.size >= 10, "cas de prevision")
    }

    @Test
    fun les_phases_correspondent_aux_cas_communs() {
        fichier.phases.forEach { cas ->
            val obtenue = CyclePhaseCalculator.calculate(
                periodDays = cas.regles.map(::jour).toSet(),
                target = jour(cas.cible),
                profile = CycleProfile.valueOf(cas.profil),
                cycleLength = cas.longueurCycle,
                periodLength = cas.longueurRegles
            )
            assertEquals(cas.phase, obtenue?.name ?: "AUCUNE", cas.nom)
        }
    }

    @Test
    fun les_previsions_correspondent_aux_cas_communs() {
        fichier.previsions.forEach { cas ->
            val obtenues = CyclePeriodForecaster.predictPeriodDays(
                periodDays = cas.regles.map(::jour).toSet(),
                profile = CycleProfile.valueOf(cas.profil),
                cycleLength = cas.longueurCycle,
                periodLength = cas.longueurRegles,
                horizonCycles = cas.horizon
            )
            assertEquals(cas.prevues.map(::jour).toSet(), obtenues, cas.nom)
        }
    }
}
