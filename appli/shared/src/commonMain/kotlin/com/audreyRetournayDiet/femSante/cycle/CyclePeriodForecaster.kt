package com.audreyRetournayDiet.femSante.cycle

/**
 * Prévisionnel des règles. Purement calculé à la volée à partir des vraies dates de règles et des
 * paramètres déclarés — **jamais** persisté. Une prédiction ne peut donc pas polluer l'historique
 * servant aux calculs futurs (aucune boucle de rétroaction).
 *
 * Garde-fou « zéro anxiété » : on ne projette que pour un profil [CycleProfile.REGULIER]. Pour
 * [CycleProfile.IRREGULIER] et [CycleProfile.ABSENT_OU_PILULE], aucune prévision.
 *
 * Mêmes conventions de dates que [CyclePhaseCalculator] (jours depuis 1970).
 */
object CyclePeriodForecaster {
    private const val DEFAULT_CYCLE_LENGTH = 28
    private const val DEFAULT_PERIOD_LENGTH = 5
    private const val DEFAULT_HORIZON_CYCLES = 3

    /**
     * @return les jours de règles prédits pour les prochains cycles, ou un ensemble vide si le
     *         profil n'est pas régulier ou si aucun historique n'est exploitable.
     */
    fun predictPeriodDays(
        periodDays: Set<Long>,
        profile: CycleProfile,
        cycleLength: Int = DEFAULT_CYCLE_LENGTH,
        periodLength: Int = DEFAULT_PERIOD_LENGTH,
        horizonCycles: Int = DEFAULT_HORIZON_CYCLES
    ): Set<Long> {
        if (profile != CycleProfile.REGULIER) return emptySet()

        val starts = CyclePhaseCalculator.periodStarts(periodDays)
        val lastStart = starts.maxOrNull() ?: return emptySet()
        val effectiveCycle = CyclePhaseCalculator.averageCycleLength(starts, cycleLength)
        val effectivePeriod = periodLength.coerceIn(1, effectiveCycle)

        val predicted = mutableSetOf<Long>()
        for (cycleIndex in 1..horizonCycles) {
            val windowStart = lastStart + effectiveCycle.toLong() * cycleIndex
            for (dayOffset in 0 until effectivePeriod) {
                predicted.add(windowStart + dayOffset)
            }
        }
        // Une prévision ne recouvre jamais un jour déjà réellement saisi comme règles.
        return predicted - periodDays
    }
}
