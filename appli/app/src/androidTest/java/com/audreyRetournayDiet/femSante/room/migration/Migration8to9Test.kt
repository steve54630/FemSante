package com.audreyRetournayDiet.femSante.room.migration

import androidx.room.testing.MigrationTestHelper
import androidx.sqlite.db.SupportSQLiteDatabase
import androidx.test.platform.app.InstrumentationRegistry
import androidx.test.ext.junit.runners.AndroidJUnit4
import com.audreyRetournayDiet.femSante.room.database.AppDatabase
import net.zetetic.database.sqlcipher.SupportOpenHelperFactory
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

/**
 * Test de la migration v8 -> v9 sur appareil, avec le vrai SQLCipher.
 * À lancer avec `./gradlew :app:connectedDebugAndroidTest` (téléphone branché).
 */
@RunWith(AndroidJUnit4::class)
class Migration8to9Test {

    private val dbName = "migration-test"

    @get:Rule
    val helper = MigrationTestHelper(
        InstrumentationRegistry.getInstrumentation(),
        AppDatabase::class.java,
        emptyList(),
        SupportOpenHelperFactory("test-passphrase".toByteArray())
    )

    @Before
    fun loadSqlCipher() {
        System.loadLibrary("sqlcipher")
    }

    private fun SupportSQLiteDatabase.count(table: String, entryId: Long): Int =
        query("SELECT COUNT(*) FROM `$table` WHERE entry_id = $entryId").use {
            it.moveToFirst()
            it.getInt(0)
        }

    private fun SupportSQLiteDatabase.painLevel(entryId: Long): Int =
        query("SELECT pain_level FROM general_state WHERE entry_id = $entryId").use {
            it.moveToFirst()
            it.getInt(0)
        }

    /** Journée complète en v8 : une ligne par sous-état. */
    private fun SupportSQLiteDatabase.insertDay(entryId: Long, date: Long) {
        execSQL("INSERT INTO daily_entry (id, user_id, date) VALUES ($entryId, '1', $date)")
        execSQL("INSERT INTO general_state (entry_id, is_tired, pain_level) VALUES ($entryId, 0, 2)")
        execSQL("INSERT INTO psychological_state (entry_id, day_quality, causes) VALUES ($entryId, 'MOYENNE', '')")
        execSQL("INSERT INTO symptom_state (entry_id, pain_zone, nausea) VALUES ($entryId, '', 0)")
        execSQL("INSERT INTO context_state (entry_id, medecine_taken) VALUES ($entryId, 0)")
        execSQL("INSERT INTO body_measurement (entry_id) VALUES ($entryId)")
    }

    @Test
    fun les_doublons_sont_dedoublonnes_en_gardant_la_ligne_la_plus_recente() {
        helper.createDatabase(dbName, 8).apply {
            execSQL("INSERT INTO user (id, login) VALUES (1, 'test@femsante.fr')")
            insertDay(entryId = 10L, date = 1_000L)
            // Doublon créé par une modification : seconde ligne, plus récente, pour la journée 10.
            execSQL("INSERT INTO general_state (entry_id, is_tired, pain_level) VALUES (10, 0, 9)")
            execSQL("INSERT INTO body_measurement (entry_id) VALUES (10)")
            // Journée saine : ne doit pas bouger.
            insertDay(entryId = 11L, date = 2_000L)
            close()
        }

        val db = helper.runMigrationsAndValidate(dbName, 9, true, MIGRATION_8_9)

        listOf("general_state", "psychological_state", "symptom_state", "context_state", "body_measurement")
            .forEach { table ->
                assertEquals("$table journée 10", 1, db.count(table, 10L))
                assertEquals("$table journée 11", 1, db.count(table, 11L))
            }
        assertEquals("on garde la ligne la plus récente", 9, db.painLevel(10L))
        assertEquals("journée saine inchangée", 2, db.painLevel(11L))
        db.close()
    }

    @Test
    fun apres_migration_un_second_sous_etat_est_refuse_et_le_replace_ecrase() {
        helper.createDatabase(dbName, 8).apply {
            execSQL("INSERT INTO user (id, login) VALUES (1, 'test@femsante.fr')")
            insertDay(entryId = 10L, date = 1_000L)
            close()
        }

        val db = helper.runMigrationsAndValidate(dbName, 9, true, MIGRATION_8_9)

        val refused = runCatching {
            db.execSQL("INSERT INTO general_state (entry_id, is_tired, pain_level) VALUES (10, 0, 5)")
        }
        assertTrue("le doublon doit être refusé par l'index unique", refused.isFailure)

        db.execSQL("INSERT OR REPLACE INTO general_state (entry_id, is_tired, pain_level) VALUES (10, 0, 7)")
        assertEquals(1, db.count("general_state", 10L))
        assertEquals(7, db.painLevel(10L))
        db.close()
    }

    @Test
    fun une_base_vide_migre_sans_erreur() {
        helper.createDatabase(dbName, 8).close()

        helper.runMigrationsAndValidate(dbName, 9, true, MIGRATION_8_9).close()
    }
}
