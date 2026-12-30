import Foundation

/// Phase du cycle d'un jour donne, pour Pour toi et le filtre « Ma phase » des recettes
/// (`CurrentCyclePhaseProvider`, Android). `nil` si aucune phase ne doit etre affichee (profil
/// « absent ou pilule ») ; `.indeterminee` si l'estimation n'est pas fiable.
struct PhaseCycleActuelle {
    let cycle: CycleSource
    let reglages: ReglagesCycleSource
    let calcul: CalculCycle

    func phase(le jour: JourCalendaire = .aujourdhui()) -> PhaseCycle? {
        calcul.phase(joursRegles: cycle.joursRegles(), cible: jour, reglages: reglages.reglages())
    }
}
