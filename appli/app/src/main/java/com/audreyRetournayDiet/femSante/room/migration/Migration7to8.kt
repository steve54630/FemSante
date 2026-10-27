package com.audreyRetournayDiet.femSante.room.migration

import androidx.room.migration.Migration
import androidx.sqlite.db.SupportSQLiteDatabase

/**
 * Migration v7 -> v8 : constipation et diarrhée dans `symptom_state`.
 *
 * Deux booléens exclusifs (règle appliquée par le ViewModel) ; le type de selles réutilise la colonne
 * `bristol_type` existante depuis la v2 (jamais renseignée jusqu'ici, donc rien à nettoyer).
 * Les journées existantes restent à 0 (non renseigné).
 */
val MIGRATION_7_8 = object : Migration(7, 8) {
    override fun migrate(db: SupportSQLiteDatabase) {
        db.execSQL("ALTER TABLE `symptom_state` ADD COLUMN `has_constipation` INTEGER NOT NULL DEFAULT 0")
        db.execSQL("ALTER TABLE `symptom_state` ADD COLUMN `has_diarrhea` INTEGER NOT NULL DEFAULT 0")
    }
}
