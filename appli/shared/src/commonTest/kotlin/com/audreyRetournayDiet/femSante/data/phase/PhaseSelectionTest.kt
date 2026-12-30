package com.audreyRetournayDiet.femSante.data.phase

import com.audreyRetournayDiet.femSante.cycle.CyclePhase
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFalse
import kotlin.test.assertNull
import kotlin.test.assertTrue

/**
 * Tests de [PhaseSelection]. Les scénarios reprennent `DailyRecipeSelectorTest` et `MicronutrientsForPhaseTest`
 * (Android) : mêmes cas, mêmes assertions ; seule la forme change (phases en entrée, positions en sortie).
 */
class PhaseSelectionTest {

    // catalogue Android : f1 (folliculaire), l1 (lutéale), f2 (folliculaire)
    private val catalogue = listOf(listOf("Folliculaire"), listOf("Lutéale"), listOf("Folliculaire"))
    private val jour = 20683L // 2026-08-18

    // --- Recette du jour (cas Android) ---

    @Test fun catalogue_vide_renvoie_null() = assertNull(PhaseSelection.recipeOfDay(emptyList(), CyclePhase.FOLLICULAIRE, jour))

    @Test fun choisit_une_recette_de_la_phase_et_la_marque_personnalisee() {
        val pick = PhaseSelection.recipeOfDay(catalogue, CyclePhase.FOLLICULAIRE, jour)!!
        assertTrue(pick.personalized)
        assertEquals(listOf("Folliculaire"), catalogue[pick.index])
    }

    @Test fun phase_indeterminee_bascule_en_repli_non_personnalise() =
        assertFalse(PhaseSelection.recipeOfDay(catalogue, CyclePhase.INDETERMINEE, jour)!!.personalized)

    @Test fun phase_nulle_bascule_en_repli_non_personnalise() =
        assertFalse(PhaseSelection.recipeOfDay(catalogue, null, jour)!!.personalized)

    @Test fun aucune_recette_de_la_phase_bascule_sur_tout_le_catalogue() {
        val pick = PhaseSelection.recipeOfDay(listOf(listOf("Lutéale")), CyclePhase.MENSTRUELLE, jour)!!
        assertFalse(pick.personalized)
        assertEquals(0, pick.index)
    }

    @Test fun resultat_stable_pour_un_meme_jour() =
        assertEquals(PhaseSelection.recipeOfDay(catalogue, CyclePhase.FOLLICULAIRE, jour), PhaseSelection.recipeOfDay(catalogue, CyclePhase.FOLLICULAIRE, jour))

    @Test fun rotation_entre_les_candidates_au_fil_des_jours() {
        val a = PhaseSelection.recipeOfDay(catalogue, CyclePhase.FOLLICULAIRE, jour)!!
        val b = PhaseSelection.recipeOfDay(catalogue, CyclePhase.FOLLICULAIRE, jour + 1)!!
        assertTrue(a.index in setOf(0, 2)); assertTrue(b.index in setOf(0, 2))
        assertTrue(a.index != b.index, "deux jours consécutifs doivent donner des recettes différentes")
    }

    // --- Cas ajoutés ---

    @Test fun l_index_renvoye_est_celui_du_catalogue_complet_pas_des_candidates() {
        // jour pair -> 1re candidate (position 0), jour impair -> 2e candidate (position 2)
        val pair = PhaseSelection.recipeOfDay(catalogue, CyclePhase.FOLLICULAIRE, 100)!!
        val impair = PhaseSelection.recipeOfDay(catalogue, CyclePhase.FOLLICULAIRE, 101)!!
        assertEquals(0, pair.index)
        assertEquals(2, impair.index)
    }

    @Test fun un_jour_avant_1970_donne_quand_meme_un_index_valide() {
        val pick = PhaseSelection.recipeOfDay(catalogue, null, -1)!!
        assertEquals(2, pick.index) // -1 mod 3
    }

    @Test fun le_repli_parcourt_tout_le_catalogue_selon_le_jour() {
        assertEquals(listOf(0, 1, 2, 0), (0L..3L).map { PhaseSelection.recipeOfDay(catalogue, null, it)!!.index })
    }

    @Test fun une_recette_toutes_phases_est_candidate_de_chaque_phase() {
        val c = listOf(listOf("Toutes"), listOf("Lutéale"))
        assertTrue(PhaseSelection.recipeOfDay(c, CyclePhase.FOLLICULAIRE, jour)!!.personalized)
        assertEquals(0, PhaseSelection.recipeOfDay(c, CyclePhase.FOLLICULAIRE, jour)!!.index)
    }

    @Test fun la_casse_du_libelle_est_ignoree() {
        assertTrue(PhaseSelection.matches(listOf("folliculaire"), "Folliculaire"))
        assertTrue(PhaseSelection.matches(listOf("TOUTES"), "Lutéale"))
        assertFalse(PhaseSelection.matches(emptyList(), "Lutéale"))
    }

    @Test fun libelles_des_phases() {
        assertEquals("Menstruelle", PhaseSelection.label(CyclePhase.MENSTRUELLE))
        assertEquals("Folliculaire", PhaseSelection.label(CyclePhase.FOLLICULAIRE))
        assertEquals("Ovulatoire", PhaseSelection.label(CyclePhase.OVULATION))
        assertEquals("Lutéale", PhaseSelection.label(CyclePhase.LUTEALE))
        assertNull(PhaseSelection.label(CyclePhase.INDETERMINEE))
        assertNull(PhaseSelection.label(null))
    }

    // --- Micronutriments (cas Android) ---

    // f1 (folliculaire seul), l1 (lutéale), t1 (toutes), n1 (non tagué)
    private val nutriments = listOf(listOf("Folliculaire"), listOf("Lutéale"), listOf("Toutes"), emptyList())

    @Test fun phase_nulle_ou_indeterminee_renvoie_une_liste_vide_sans_repli() {
        assertTrue(PhaseSelection.micronutrients(nutriments, null).isEmpty())
        assertTrue(PhaseSelection.micronutrients(nutriments, CyclePhase.INDETERMINEE).isEmpty())
    }

    @Test fun phase_connue_inclut_la_phase_et_toutes_mais_jamais_un_non_tague() {
        assertEquals(listOf(0, 2), PhaseSelection.micronutrients(nutriments, CyclePhase.FOLLICULAIRE))
        assertEquals(listOf(1, 2), PhaseSelection.micronutrients(nutriments, CyclePhase.LUTEALE))
    }

    @Test fun aucune_fiche_taguee_pour_la_phase_renvoie_une_liste_vide() =
        assertTrue(PhaseSelection.micronutrients(listOf(listOf("Folliculaire")), CyclePhase.LUTEALE).isEmpty())

    @Test fun un_catalogue_vide_de_micronutriments_renvoie_une_liste_vide() =
        assertTrue(PhaseSelection.micronutrients(emptyList(), CyclePhase.LUTEALE).isEmpty())
}
