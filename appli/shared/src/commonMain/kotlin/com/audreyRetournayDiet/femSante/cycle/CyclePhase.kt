package com.audreyRetournayDiet.femSante.cycle

/**
 * Phase du cycle menstruel estimée pour une date donnée.
 * [INDETERMINEE] couvre les cas où l'estimation n'est pas fiable (historique absent,
 * retard anormal) — on préfère « indéterminée » à une fausse information (zéro anxiété).
 */
enum class CyclePhase {
    MENSTRUELLE,
    FOLLICULAIRE,
    OVULATION,
    LUTEALE,
    INDETERMINEE
}

/**
 * Profil de cycle déclaré par l'utilisatrice. Conditionne tout l'affichage du suivi de cycle
 * (règle « zéro anxiété ») :
 *
 * - [REGULIER] : phases + prédictions classiques.
 * - [IRREGULIER] : phase estimée si possible, mais **jamais** de compte à rebours.
 * - [ABSENT_OU_PILULE] : pas de cadran de cycle, suivi purement déclaratif.
 *
 * Tant que l'utilisatrice n'a pas répondu, on retient [IRREGULIER] par défaut : c'est le mode le
 * plus prudent (aucune prédiction, aucune promesse fausse).
 */
enum class CycleProfile {
    REGULIER,
    IRREGULIER,
    ABSENT_OU_PILULE
}
