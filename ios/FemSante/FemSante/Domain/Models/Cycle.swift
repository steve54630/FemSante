import Foundation

/// Profil de cycle declare (`CycleProfile`, Android). Les valeurs brutes sont celles d'Android.
/// Tant que l'utilisatrice n'a pas repondu : `.irregulier`, le mode le plus prudent (aucune prediction).
enum ProfilCycle: String, CaseIterable, Codable {
    case regulier = "REGULIER"
    case irregulier = "IRREGULIER"
    case absentOuPilule = "ABSENT_OU_PILULE"
}

/// Abondance du flux (`FlowLevel`, Android).
enum NiveauFlux: String, CaseIterable, Codable {
    case leger = "LEGER"
    case moyen = "MOYEN"
    case abondant = "ABONDANT"
}

/// Observation de cycle d'une journee (`CycleDayEntity`, Android) : regles, flux, spotting.
struct JourCycle: Equatable {
    let jour: JourCalendaire
    var estRegles: Bool
    /// Pertinent seulement si `estRegles` ; sinon `nil`.
    var flux: NiveauFlux?
    var spotting: Bool

    init(jour: JourCalendaire, estRegles: Bool = false, flux: NiveauFlux? = nil, spotting: Bool = false) {
        self.jour = jour
        self.estRegles = estRegles
        self.flux = estRegles ? flux : nil
        self.spotting = spotting
    }
}

/// Reglages du suivi (`UserStore.getCycleProfile/Length/PeriodLength`, Android).
struct ReglagesCycle: Codable, Equatable {
    var profil: ProfilCycle = .irregulier
    var longueurCycle: Int = 28
    var longueurRegles: Int = 5
    /// `false` tant que l'utilisatrice n'a jamais repondu (`hasCycleProfile()`, Android).
    var estRenseigne: Bool = false
}
