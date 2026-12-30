import Foundation

/// Schema de la base iOS. **Meme modele que la base Room d'Android** (memes tables, memes colonnes) :
/// c'est ce qui permet de suivre Android sans reflechir. Un test compare ce schema a celui qu'Android
/// exporte (`appli/app/schemas/.../<version>.json`, copie dans l'app a la compilation) : si Android
/// evolue, le test echoue tant qu'iOS n'a pas la migration correspondante.
///
/// Numerotation propre a iOS (`PRAGMA user_version`) : on n'a aucune donnee a migrer depuis les anciennes
/// versions d'Android, la migration 1 cree directement le schema Android courant.
enum MigrationsBase {
    /// Version du schema Android que les migrations ci-dessous reproduisent.
    static let versionAndroidSuivie = 9

    /// `migrations[n]` fait passer de la version n a n + 1.
    static let migrations: [[String]] = [
        // 1 : schema Android v9
        [
            "CREATE TABLE IF NOT EXISTS `user` (`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, `login` TEXT NOT NULL)",
            "CREATE UNIQUE INDEX IF NOT EXISTS `index_user_login` ON `user` (`login`)",

            "CREATE TABLE IF NOT EXISTS `daily_entry` (`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, `user_id` TEXT NOT NULL, `date` INTEGER NOT NULL, FOREIGN KEY(`user_id`) REFERENCES `user`(`id`) ON UPDATE NO ACTION ON DELETE CASCADE )",
            "CREATE UNIQUE INDEX IF NOT EXISTS `index_daily_entry_user_id_date` ON `daily_entry` (`user_id`, `date`)",

            "CREATE TABLE IF NOT EXISTS `general_state` (`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, `entry_id` INTEGER NOT NULL, `is_tired` INTEGER NOT NULL, `pain_level` INTEGER NOT NULL, `bed_time` INTEGER, `wake_time` INTEGER, FOREIGN KEY(`entry_id`) REFERENCES `daily_entry`(`id`) ON UPDATE NO ACTION ON DELETE CASCADE )",
            "CREATE UNIQUE INDEX IF NOT EXISTS `index_general_state_entry_id` ON `general_state` (`entry_id`)",

            "CREATE TABLE IF NOT EXISTS `psychological_state` (`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, `day_quality` TEXT NOT NULL, `entry_id` INTEGER NOT NULL, `causes` TEXT NOT NULL, `autres` TEXT, `is_emotionally_difficult_day` INTEGER NOT NULL DEFAULT 0, `gratitude` TEXT, FOREIGN KEY(`entry_id`) REFERENCES `daily_entry`(`id`) ON UPDATE NO ACTION ON DELETE CASCADE )",
            "CREATE UNIQUE INDEX IF NOT EXISTS `index_psychological_state_entry_id` ON `psychological_state` (`entry_id`)",

            "CREATE TABLE IF NOT EXISTS `symptom_state` (`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, `entry_id` INTEGER NOT NULL, `pain_zone` TEXT NOT NULL, `nausea` INTEGER NOT NULL, `others` TEXT, `has_constipation` INTEGER NOT NULL DEFAULT 0, `has_diarrhea` INTEGER NOT NULL DEFAULT 0, `bristol_type` TEXT NOT NULL DEFAULT 'NON_RENSEIGNE', `pain_by_zone` TEXT NOT NULL DEFAULT '', FOREIGN KEY(`entry_id`) REFERENCES `daily_entry`(`id`) ON UPDATE NO ACTION ON DELETE CASCADE )",
            "CREATE UNIQUE INDEX IF NOT EXISTS `index_symptom_state_entry_id` ON `symptom_state` (`entry_id`)",

            "CREATE TABLE IF NOT EXISTS `context_state` (`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, `entry_id` INTEGER NOT NULL, `physical_activity` TEXT, `activity_detail` TEXT, `medecine_taken` INTEGER NOT NULL, `medication_list` TEXT, `diet_morning` TEXT, `diet_noon` TEXT, `diet_evening` TEXT, FOREIGN KEY(`entry_id`) REFERENCES `daily_entry`(`id`) ON UPDATE NO ACTION ON DELETE CASCADE )",
            "CREATE UNIQUE INDEX IF NOT EXISTS `index_context_state_entry_id` ON `context_state` (`entry_id`)",

            "CREATE TABLE IF NOT EXISTS `body_measurement` (`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, `entry_id` INTEGER NOT NULL, `weight` REAL, `waist` REAL, `hips` REAL, `thighs` REAL, `chest` REAL, `arms` REAL, FOREIGN KEY(`entry_id`) REFERENCES `daily_entry`(`id`) ON UPDATE NO ACTION ON DELETE CASCADE )",
            "CREATE UNIQUE INDEX IF NOT EXISTS `index_body_measurement_entry_id` ON `body_measurement` (`entry_id`)",

            "CREATE TABLE IF NOT EXISTS `cycle_day` (`id` INTEGER PRIMARY KEY AUTOINCREMENT NOT NULL, `user_id` TEXT NOT NULL, `date` INTEGER NOT NULL, `is_period` INTEGER NOT NULL, `flow` TEXT, `spotting` INTEGER NOT NULL)",
            "CREATE UNIQUE INDEX IF NOT EXISTS `index_cycle_day_user_id_date` ON `cycle_day` (`user_id`, `date`)",
        ],
    ]

    /// Applique les migrations manquantes, chacune dans sa transaction.
    static func appliquer(sur base: BaseChiffree) throws {
        let actuelle = base.versionSchema
        guard actuelle < migrations.count else { return }
        for numero in actuelle..<migrations.count {
            try base.transaction {
                for sql in migrations[numero] { try base.executer(sql) }
            }
            base.versionSchema = numero + 1
        }
    }
}
