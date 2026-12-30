package com.audreyRetournayDiet.femSante.cycle

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

/**
 * Tests de caractérisation du cycle, repris des tests Android (`CyclePhaseCalculatorTest` et
 * `CyclePeriodForecasterTest`) : mêmes scénarios, mêmes assertions. Seule la représentation des dates
 * change (jours depuis 1970). Le jour 0 du scénario est `start`.
 */
class CycleCharacterizationTest {

    private val start = 19723L // 2024-01-01

    private fun phase(
        periods: Set<Long>, target: Long, profile: CycleProfile = CycleProfile.REGULIER,
        cycleLength: Int = 28, periodLength: Int = 5
    ) = CyclePhaseCalculator.calculate(periods, target, profile, cycleLength, periodLength)

    // --- Phase ---

    @Test fun profil_absent_ou_pilule_masque_la_phase() =
        assertNull(phase(setOf(start), start, CycleProfile.ABSENT_OU_PILULE))

    @Test fun historique_vide_donne_indeterminee() =
        assertEquals(CyclePhase.INDETERMINEE, phase(emptySet(), start))

    @Test fun pendant_les_regles_la_phase_est_menstruelle() =
        assertEquals(CyclePhase.MENSTRUELLE, phase(setOf(start), start + 2))

    @Test fun apres_les_regles_avant_ovulation_la_phase_est_folliculaire() =
        assertEquals(CyclePhase.FOLLICULAIRE, phase(setOf(start), start + 7))

    @Test fun au_milieu_du_cycle_la_phase_est_ovulation() =
        assertEquals(CyclePhase.OVULATION, phase(setOf(start), start + 14))

    @Test fun en_fin_de_cycle_la_phase_est_luteale() =
        assertEquals(CyclePhase.LUTEALE, phase(setOf(start), start + 24))

    @Test fun un_retard_anormal_donne_indeterminee() =
        assertEquals(CyclePhase.INDETERMINEE, phase(setOf(start), start + 60, CycleProfile.IRREGULIER))

    @Test fun la_longueur_moyenne_du_cycle_decale_l_ovulation() =
        // Deux débuts espacés de 30 jours -> cycle moyen 30, ovulation ~ J16 : J14 reste folliculaire.
        assertEquals(CyclePhase.FOLLICULAIRE, phase(setOf(start, start + 30), start + 30 + 14))

    @Test fun les_jours_de_regles_consecutifs_comptent_comme_un_seul_debut() =
        assertEquals(CyclePhase.MENSTRUELLE, phase(setOf(start, start + 1, start + 2), start + 2))

    @Test fun la_longueur_de_cycle_declaree_decale_l_ovulation_sans_historique() =
        assertEquals(CyclePhase.FOLLICULAIRE, phase(setOf(start), start + 14, cycleLength = 32))

    @Test fun la_duree_des_regles_declaree_elargit_la_fenetre_menstruelle() =
        assertEquals(CyclePhase.MENSTRUELLE, phase(setOf(start), start + 6, periodLength = 7))

    // --- Prévision ---

    private fun predict(
        periods: Set<Long>, profile: CycleProfile = CycleProfile.REGULIER, cycleLength: Int = 28,
        periodLength: Int = 5, horizon: Int = 3
    ) = CyclePeriodForecaster.predictPeriodDays(periods, profile, cycleLength, periodLength, horizon)

    @Test fun profil_irregulier_ne_predit_rien() =
        assertTrue(predict(setOf(start), CycleProfile.IRREGULIER).isEmpty())

    @Test fun profil_absent_ou_pilule_ne_predit_rien() =
        assertTrue(predict(setOf(start), CycleProfile.ABSENT_OU_PILULE).isEmpty())

    @Test fun sans_historique_aucune_prevision() = assertTrue(predict(emptySet()).isEmpty())

    @Test fun un_seul_debut_projette_les_cycles_suivants_avec_les_valeurs_par_defaut() {
        val result = predict(setOf(start))
        assertEquals(15, result.size)
        assertTrue(start + 28 in result)
        assertTrue(start + 28 + 4 in result)
        assertFalse(start + 28 + 5 in result)
        assertTrue(start + 56 in result)
        assertTrue(start + 84 in result)
    }

    @Test fun la_duree_des_regles_declaree_fixe_la_taille_de_la_fenetre() {
        val result = predict(setOf(start), periodLength = 7, horizon = 1)
        assertEquals(7, result.size)
        assertTrue(start + 28 in result)
        assertTrue(start + 28 + 6 in result)
        assertFalse(start + 28 + 7 in result)
    }

    @Test fun la_longueur_de_cycle_declaree_decale_la_fenetre_sans_historique() {
        val result = predict(setOf(start), cycleLength = 32, horizon = 1)
        assertTrue(start + 32 in result)
        assertFalse(start + 28 in result)
    }

    @Test fun avec_assez_d_historique_la_moyenne_reelle_prime_sur_la_valeur_declaree() {
        val second = start + 30
        val result = predict(setOf(start, second), horizon = 1)
        assertTrue(second + 30 in result)
        assertFalse(second + 28 in result)
    }

    @Test fun l_horizon_limite_le_nombre_de_cycles_projetes() {
        val result = predict(setOf(start), horizon = 1)
        assertEquals(5, result.size)
        assertFalse(start + 56 in result)
    }

    @Test fun les_jours_de_regles_consecutifs_comptent_comme_un_seul_debut_en_prevision() =
        assertTrue(start + 28 in predict(setOf(start, start + 1, start + 2), horizon = 1))
}
