package com.audreyRetournayDiet.femSante.repository.local

import android.content.Context
import com.audreyRetournayDiet.femSante.room.database.AppDatabase
import com.audreyRetournayDiet.femSante.shared.UserStore
import dagger.hilt.android.qualifiers.ApplicationContext
import java.io.File
import javax.inject.Inject

/**
 * Efface du téléphone les données d'un compte supprimé : journal et cycle (Room), liste de
 * courses, récapitulatifs PDF en cache, puis session et préférences.
 *
 * La base n'est pas détruite en entier : un autre compte peut l'utiliser sur le même appareil.
 */
class LocalAccountEraser @Inject constructor(
    @ApplicationContext private val context: Context,
    private val database: AppDatabase,
    private val shoppingList: ShoppingListStore,
    private val userStore: UserStore
) {

    suspend fun erase(email: String) {
        database.userDao().deleteAccountData(email)
        shoppingList.clear()
        File(context.cacheDir, "reports").deleteRecursively()
        // En dernier : tant que la session existe, l'opération peut être rejouée.
        userStore.clearSession()
    }
}
