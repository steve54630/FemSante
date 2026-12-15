package com.audreyRetournayDiet.femSante.room.dao

import android.content.Context
import androidx.room.Room
import androidx.sqlite.db.SimpleSQLiteQuery
import androidx.test.core.app.ApplicationProvider
import com.audreyRetournayDiet.femSante.room.database.AppDatabase
import com.audreyRetournayDiet.femSante.room.entity.BodyMeasurementEntity
import com.audreyRetournayDiet.femSante.room.entity.ContextStateEntity
import com.audreyRetournayDiet.femSante.room.entity.GeneralStateEntity
import com.audreyRetournayDiet.femSante.room.entity.PsychologicalStateEntity
import com.audreyRetournayDiet.femSante.room.entity.SymptomStateEntity
import com.audreyRetournayDiet.femSante.room.entity.UserEntity
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/**
 * Tests du DAO maître du journal sur une base Room en mémoire (SQLite standard, sans SQLCipher :
 * on teste la logique de persistance, pas le chiffrement).
 *
 * Invariant visé : une journée a **exactement une** ligne par table de sous-état, quelle que soit
 * la façon dont elle a été enregistrée ou modifiée.
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class DailyEntryDaoTest {

    private lateinit var db: AppDatabase
    private lateinit var dao: DailyEntryDao
    private lateinit var userId: String

    private val childTables = listOf(
        "general_state", "psychological_state", "symptom_state", "context_state", "body_measurement"
    )

    @Before
    fun setUp() = runBlocking {
        val context = ApplicationProvider.getApplicationContext<Context>()
        db = Room.inMemoryDatabaseBuilder(context, AppDatabase::class.java)
            .allowMainThreadQueries()
            .build()
        dao = db.dailyDao()
        userId = db.userDao().insert(UserEntity(login = "test@femsante.fr")).toString()
    }

    @After
    fun tearDown() {
        db.close()
    }

    private fun count(table: String, entryId: Long): Int =
        db.query(SimpleSQLiteQuery("SELECT COUNT(*) FROM $table WHERE entry_id = $entryId")).use {
            it.moveToFirst()
            it.getInt(0)
        }

    private fun countAll(table: String): Int =
        db.query(SimpleSQLiteQuery("SELECT COUNT(*) FROM $table")).use {
            it.moveToFirst()
            it.getInt(0)
        }

    private suspend fun insertDay(date: Long, pain: Int = 3): Long {
        dao.insertFullDailyEntry(
            userId = userId,
            date = date,
            general = GeneralStateEntity(entryId = 0L, painLevel = pain),
            psy = PsychologicalStateEntity(entryId = 0L),
            symptom = SymptomStateEntity(entryId = 0L),
            context = ContextStateEntity(entryId = 0L),
            measurement = BodyMeasurementEntity(entryId = 0L)
        )
        return dao.getFullEntryByDate(userId, date)!!.dailyEntry.id
    }

    @Test
    fun `une nouvelle journee cree une seule ligne par sous-etat`() = runBlocking {
        val id = insertDay(date = 1_000L)

        childTables.forEach { assertEquals("table $it", 1, count(it, id)) }
    }

    @Test
    fun `modifier une journee avec les entites relues remplace les lignes existantes`() = runBlocking {
        val id = insertDay(date = 1_000L, pain = 3)
        val loaded = dao.getFullEntry(userId, id)!!

        // Cas nominal de l'écran de modification : entités relues (id conservés) puis modifiées.
        dao.editFullDailyEntry(
            userId = userId,
            id = id,
            general = loaded.generalState!!.copy(painLevel = 8),
            psy = loaded.psychologicalState!!,
            symptom = loaded.symptomsState!!,
            context = loaded.contextState!!,
            measurement = loaded.measurement!!
        )

        childTables.forEach { assertEquals("table $it", 1, count(it, id)) }
        assertEquals(8, dao.getFullEntry(userId, id)!!.generalState!!.painLevel)
    }

    @Test
    fun `modifier une journee avec des sous-etats neufs ne cree pas de doublon`() = runBlocking {
        val id = insertDay(date = 1_000L, pain = 3)

        // Cas à risque : le formulaire repart d'entités par défaut (id = 0), par exemple après
        // un rechargement raté suivi de resetStates(). Chaque table doit rester à une ligne.
        dao.editFullDailyEntry(
            userId = userId,
            id = id,
            general = GeneralStateEntity(entryId = 0L, painLevel = 9),
            psy = PsychologicalStateEntity(entryId = 0L),
            symptom = SymptomStateEntity(entryId = 0L),
            context = ContextStateEntity(entryId = 0L),
            measurement = BodyMeasurementEntity(entryId = 0L)
        )

        childTables.forEach { assertEquals("table $it", 1, count(it, id)) }
        assertEquals(9, dao.getFullEntry(userId, id)!!.generalState!!.painLevel)
    }

    @Test
    fun `enregistrer deux fois la meme date ne laisse qu'une journee et aucun orphelin`() = runBlocking {
        insertDay(date = 2_000L, pain = 2)
        val secondId = insertDay(date = 2_000L, pain = 7)

        assertEquals(1, countAll("daily_entry"))
        childTables.forEach { assertEquals("table $it", 1, countAll(it)) }
        assertEquals(7, dao.getFullEntry(userId, secondId)!!.generalState!!.painLevel)
    }

    @Test
    fun `modifier une journee inexistante n'ecrit rien`() = runBlocking {
        dao.editFullDailyEntry(
            userId = userId,
            id = 999L,
            general = GeneralStateEntity(entryId = 0L),
            psy = PsychologicalStateEntity(entryId = 0L),
            symptom = SymptomStateEntity(entryId = 0L),
            context = ContextStateEntity(entryId = 0L),
            measurement = BodyMeasurementEntity(entryId = 0L)
        )

        childTables.forEach { assertEquals("table $it", 0, countAll(it)) }
    }

    @Test
    fun `supprimer une journee supprime ses sous-etats`() = runBlocking {
        val id = insertDay(date = 3_000L)
        assertNotNull(dao.getFullEntry(userId, id))

        dao.deleteFullEntry(userId, id)

        assertNull(dao.getFullEntry(userId, id))
        childTables.forEach { assertEquals("table $it", 0, countAll(it)) }
    }

    @Test
    fun `une journee est relue avec ses cinq sous-etats`() = runBlocking {
        val id = insertDay(date = 4_000L, pain = 5)

        val full = dao.getFullEntry(userId, id)!!

        assertNotNull(full.generalState)
        assertNotNull(full.psychologicalState)
        assertNotNull(full.symptomsState)
        assertNotNull(full.contextState)
        assertNotNull(full.measurement)
        assertEquals(5, full.generalState!!.painLevel)
    }
}
