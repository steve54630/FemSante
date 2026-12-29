package com.audreyRetournayDiet.femSante.room.dao

import android.content.Context
import androidx.room.Room
import androidx.sqlite.db.SimpleSQLiteQuery
import androidx.test.core.app.ApplicationProvider
import com.audreyRetournayDiet.femSante.room.database.AppDatabase
import com.audreyRetournayDiet.femSante.room.entity.UserEntity
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config

/** La suppression d'un compte efface tout ce qui lui appartient, et rien d'autre. */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [34])
class UserDaoAccountDeletionTest {

    private lateinit var db: AppDatabase

    @Before
    fun setUp() {
        val context = ApplicationProvider.getApplicationContext<Context>()
        db = Room.inMemoryDatabaseBuilder(context, AppDatabase::class.java)
            .allowMainThreadQueries()
            .build()
    }

    @After
    fun tearDown() {
        db.close()
    }

    private suspend fun accountWithData(login: String): Long {
        val id = db.userDao().insert(UserEntity(login = login))
        val sql = db.openHelper.writableDatabase
        sql.execSQL("INSERT INTO daily_entry (user_id, date) VALUES ('$id', 1)")
        sql.execSQL(
            "INSERT INTO cycle_day (user_id, date, is_period, flow, spotting) VALUES ('$id', 1, 1, NULL, 0)"
        )
        return id
    }

    private fun count(table: String): Int =
        db.query(SimpleSQLiteQuery("SELECT COUNT(*) FROM $table")).use {
            it.moveToFirst()
            it.getInt(0)
        }

    @Test
    fun `efface le compte et son suivi sans toucher aux autres`() = runBlocking {
        accountWithData("partante@femsante.fr")
        val other = accountWithData("restante@femsante.fr")

        db.userDao().deleteAccountData("partante@femsante.fr")

        assertEquals(listOf(other), db.userDao().getIdsByLogin("restante@femsante.fr"))
        assertEquals(1, count("user"))
        assertEquals(1, count("daily_entry"))
        assertEquals(1, count("cycle_day"))
    }

    @Test
    fun `efface aussi les profils du meme compte saisis avec une autre casse`() = runBlocking {
        accountWithData("Test@femsante.fr")
        accountWithData("test@femsante.fr")

        db.userDao().deleteAccountData("test@femsante.fr")

        assertEquals(0, count("user"))
        assertEquals(0, count("daily_entry"))
        assertEquals(0, count("cycle_day"))
    }
}
