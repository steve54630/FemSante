package com.audreyRetournayDiet.femSante.cycle

/**
 * Estime la phase du cycle pour un jour donné, à partir de l'historique des jours de règles.
 * Logique purement déclarative et sans prédiction : on ne calcule **jamais** de date future ici.
 *
 * **Dates** : le code commun n'a pas `java.time`. Un jour est donc un entier « nombre de jours
 * depuis le 1er janvier 1970 » (`LocalDate.toEpochDay()` côté Android, calendrier grégorien en UTC
 * côté iOS). Aucune heure, aucun fuseau : un jour = un entier.
 *
 * Paramètres :
 * - longueur de cycle = moyenne réelle de l'historique si disponible, sinon la valeur déclarée par
 *   l'utilisatrice ([cycleLength]) ; bornée à [MIN_CYCLE_LENGTH]..[MAX_CYCLE_LENGTH] ;
 * - durée des règles = valeur déclarée ([periodLength]) ;
 * - phase lutéale = [LUTEAL_LENGTH] jours (constante physiologique usuelle) ;
 * - au-delà de [MAX_REASONABLE_GAP] jours depuis les dernières règles → [CyclePhase.INDETERMINEE].
 */
object CyclePhaseCalculator {
    private const val DEFAULT_CYCLE_LENGTH = 28
    private const val DEFAULT_PERIOD_LENGTH = 5
    private const val MIN_CYCLE_LENGTH = 21
    private const val MAX_CYCLE_LENGTH = 35
    private const val LUTEAL_LENGTH = 14
    private const val MAX_REASONABLE_GAP = 45

    /**
     * @param periodDays   jours de règles réellement saisis (jours depuis 1970).
     * @param target       jour dont on veut la phase.
     * @return la phase estimée, ou `null` si aucune phase ne doit être affichée (profil
     *         [CycleProfile.ABSENT_OU_PILULE]).
     */
    fun calculate(
        periodDays: Set<Long>,
        target: Long,
        profile: CycleProfile,
        cycleLength: Int = DEFAULT_CYCLE_LENGTH,
        periodLength: Int = DEFAULT_PERIOD_LENGTH
    ): CyclePhase? {
        if (profile == CycleProfile.ABSENT_OU_PILULE) return null

        val starts = periodStarts(periodDays)
        val lastStart = starts.filter { it <= target }.maxOrNull() ?: return CyclePhase.INDETERMINEE

        val daysSinceStart = (target - lastStart).toInt() // 0 = 1er jour
        if (daysSinceStart > MAX_REASONABLE_GAP) return CyclePhase.INDETERMINEE

        val effectiveCycleLength = averageCycleLength(starts, cycleLength)
        val ovulationIndex = effectiveCycleLength - LUTEAL_LENGTH // index 0-based du jour d'ovulation

        return when {
            daysSinceStart < periodLength -> CyclePhase.MENSTRUELLE
            daysSinceStart < ovulationIndex - 1 -> CyclePhase.FOLLICULAIRE
            daysSinceStart <= ovulationIndex + 1 -> CyclePhase.OVULATION
            else -> CyclePhase.LUTEALE
        }
    }

    /** Un « début de règles » = un jour de règles dont la veille n'est pas un jour de règles. */
    internal fun periodStarts(periodDays: Set<Long>): List<Long> =
        periodDays.filter { it - 1 !in periodDays }.sorted()

    /** Moyenne réelle des écarts si l'historique le permet, sinon la valeur déclarée. */
    internal fun averageCycleLength(starts: List<Long>, declared: Int): Int {
        if (starts.size < 2) return declared.coerceIn(MIN_CYCLE_LENGTH, MAX_CYCLE_LENGTH)
        val gaps = starts.zipWithNext { a, b -> (b - a).toInt() }
        return gaps.average().toInt().coerceIn(MIN_CYCLE_LENGTH, MAX_CYCLE_LENGTH)
    }
}
