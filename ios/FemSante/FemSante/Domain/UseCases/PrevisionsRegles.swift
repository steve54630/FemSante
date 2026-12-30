import Foundation

/// Jours de regles **prevus** (`CalendarViewModel.computeForecast`, Android) : le calcul partage, moins les
/// jours deja traites. Un jour que l'utilisatrice a confirme ou decoche ne doit plus apparaitre comme prevu.
/// Jamais enregistres : recalcules a chaque affichage.
enum PrevisionsRegles {
    static let horizonEnCycles = 3

    static func jours(cycle: CycleSource?, reglages: ReglagesCycle, calcul: CalculCycle) -> Set<JourCalendaire> {
        guard let cycle else { return [] }
        return calcul.previsions(joursRegles: cycle.joursRegles(), reglages: reglages, horizon: horizonEnCycles)
            .subtracting(cycle.joursSaisis())
    }
}
