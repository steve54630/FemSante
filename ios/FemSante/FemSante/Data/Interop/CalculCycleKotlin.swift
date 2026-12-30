import Foundation
import Shared

/// **Seul point d'appel** du calcul du cycle Kotlin (`CyclePhaseCalculator`, `CyclePeriodForecaster` de
/// `:shared`) : le meme code qu'Android. Aucune regle de cycle n'est ecrite en Swift.
struct CalculCycleKotlin: CalculCycle {

    func phase(joursRegles: Set<JourCalendaire>, cible: JourCalendaire, reglages: ReglagesCycle) -> PhaseCycle? {
        let resultat = CyclePhaseCalculator.shared.calculate(
            periodDays: versKotlin(joursRegles),
            target: cible.jourEpoch,
            profile: reglages.profil.versKotlin,
            cycleLength: Int32(reglages.longueurCycle),
            periodLength: Int32(reglages.longueurRegles)
        )
        return resultat.map(PhaseCycle.init)
    }

    func previsions(joursRegles: Set<JourCalendaire>, reglages: ReglagesCycle, horizon: Int) -> Set<JourCalendaire> {
        let prevus = CyclePeriodForecaster.shared.predictPeriodDays(
            periodDays: versKotlin(joursRegles),
            profile: reglages.profil.versKotlin,
            cycleLength: Int32(reglages.longueurCycle),
            periodLength: Int32(reglages.longueurRegles),
            horizonCycles: Int32(horizon)
        )
        return Set(prevus.map { JourCalendaire(jourEpoch: $0.int64Value) })
    }

    private func versKotlin(_ jours: Set<JourCalendaire>) -> Set<KotlinLong> {
        Set(jours.map { KotlinLong(value: $0.jourEpoch) })
    }
}

private extension ProfilCycle {
    var versKotlin: CycleProfile {
        switch self {
        case .regulier: .regulier
        case .irregulier: .irregulier
        case .absentOuPilule: .absentOuPilule
        }
    }
}

private extension PhaseCycle {
    init(_ phase: CyclePhase) {
        switch phase {
        case .menstruelle: self = .menstruelle
        case .folliculaire: self = .folliculaire
        case .ovulation: self = .ovulation
        case .luteale: self = .luteale
        default: self = .indeterminee
        }
    }
}
