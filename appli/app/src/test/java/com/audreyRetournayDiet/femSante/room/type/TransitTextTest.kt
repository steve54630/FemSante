package com.audreyRetournayDiet.femSante.room.type

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class TransitTextTest {

    @Test
    fun `rien a signaler donne null`() {
        assertNull(transitText(hasConstipation = false, hasDiarrhea = false, stoolType = BristolType.NON_RENSEIGNE))
    }

    @Test
    fun `constipation avec ou sans type`() {
        assertEquals("constipation", transitText(true, false, BristolType.NON_RENSEIGNE))
        assertEquals(
            "constipation (type 3 : en forme de saucisse, avec des craquelures)",
            transitText(true, false, BristolType.TYPE_3)
        )
    }

    @Test
    fun `diarrhee avec ou sans type`() {
        assertEquals("diarrhée (type 7 : liquide, sans morceaux solides)", transitText(false, true, BristolType.TYPE_7))
        assertEquals("diarrhée", transitText(false, true, BristolType.NON_RENSEIGNE))
    }

    @Test
    fun `un type incoherent avec le choix n'est pas affiche`() {
        // Type de diarrhée alors que seule la constipation est choisie.
        assertEquals("constipation", transitText(true, false, BristolType.TYPE_7))
        assertEquals("diarrhée", transitText(false, true, BristolType.TYPE_1))
    }

    @Test
    fun `la liste proposee depend du choix et exclut le type 4`() {
        assertTrue(BristolType.typesFor(false, false).isEmpty())
        assertEquals(listOf(BristolType.TYPE_1, BristolType.TYPE_2, BristolType.TYPE_3), BristolType.typesFor(true, false))
        assertEquals(listOf(BristolType.TYPE_5, BristolType.TYPE_6, BristolType.TYPE_7), BristolType.typesFor(false, true))
        assertTrue(BristolType.TYPE_4 !in BristolType.typesFor(true, true))
    }

    @Test
    fun `les types proposes ont un libelle d'affichage numerote`() {
        assertEquals("Type 7 — liquide, sans morceaux solides", BristolType.TYPE_7.displayName)
        assertNull(BristolType.TYPE_4.displayName)
        assertTrue((BristolType.CONSTIPATION_TYPES + BristolType.DIARRHEA_TYPES).all { it.displayName != null })
    }
}
