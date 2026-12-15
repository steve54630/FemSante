package com.audreyRetournayDiet.femSante.room.migration

import androidx.room.migration.Migration
import androidx.sqlite.db.SupportSQLiteDatabase

/** Tables de sous-états d'une journée : une seule ligne par `entry_id` doit exister. */
private val SUB_STATE_TABLES = listOf(
    "general_state",
    "psychological_state",
    "symptom_state",
    "context_state",
    "body_measurement"
)

/**
 * Migration v8 -> v9 : une seule ligne par journée dans chaque table de sous-état.
 *
 * Jusqu'ici l'index sur `entry_id` n'était pas unique et une modification pouvait insérer une
 * seconde ligne au lieu de remplacer la première (id à 0 + REPLACE). On garde, pour chaque
 * journée, la ligne la plus récente (id le plus élevé) : c'est celle que Room relisait déjà
 * (la dernière ligne lue l'emporte dans une relation un-à-un), donc rien ne change à l'écran.
 * L'index devient ensuite unique pour que le REPLACE écrase désormais la ligne existante.
 */
val MIGRATION_8_9 = object : Migration(8, 9) {
    override fun migrate(db: SupportSQLiteDatabase) {
        SUB_STATE_TABLES.forEach { table ->
            db.execSQL("DELETE FROM `$table` WHERE `id` NOT IN (SELECT MAX(`id`) FROM `$table` GROUP BY `entry_id`)")
            db.execSQL("DROP INDEX IF EXISTS `index_${table}_entry_id`")
            db.execSQL("CREATE UNIQUE INDEX IF NOT EXISTS `index_${table}_entry_id` ON `$table` (`entry_id`)")
        }
    }
}
