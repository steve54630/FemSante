import Foundation
import Observation

/// Detail d'un jour : saisie du cycle et phase estimee (`DayDetailActivity`, partie cycle).
///
/// Comme Android, **chaque changement est enregistre tout de suite** (pas de bouton Enregistrer), et un jour
/// prevu mais pas encore saisi est pre-coche « regles » a titre de prevision : rien n'est ecrit tant que
/// l'utilisatrice ne touche pas un controle (opt-out).
@MainActor @Observable
final class DetailJourViewModel {
    let jour: JourCalendaire

    private let cycle: CycleSource?
    private let reglages: ReglagesCycleSource
    private let calcul: CalculCycle
    /// Android n'ecrit rien sans compte (`userId` vide) : on fait pareil.
    private let peutEnregistrer: Bool

    private(set) var estRegles = false
    private(set) var flux: NiveauFlux?
    private(set) var spotting = false
    /// Le jour est coche a cause de la prevision, pas d'une saisie.
    private(set) var previsionAffichee = false
    private(set) var phase: PhaseCycle?
    /// Message a montrer si l'enregistrement a echoue.
    var erreur: String?

    init(jour: JourCalendaire, cycle: CycleSource?, reglages: ReglagesCycleSource, calcul: CalculCycle, peutEnregistrer: Bool) {
        self.jour = jour
        self.cycle = cycle
        self.reglages = reglages
        self.calcul = calcul
        self.peutEnregistrer = peutEnregistrer
    }

    var titre: String { jour.titreLong }

    /// « Phase estimée : Menstruelle », masquee tant que le profil n'est pas renseigne ou si aucune phase n'a de sens.
    var libellePhase: String? { phase.map { "Phase estimée : \($0.libelleAffiche)" } }

    func charger() {
        let saisie = cycle?.jour(jour)
        let reglagesActuels = reglages.reglages()
        let prevu = saisie == nil && PrevisionsRegles.jours(cycle: cycle, reglages: reglagesActuels, calcul: calcul).contains(jour)
        previsionAffichee = prevu
        estRegles = saisie?.estRegles == true || prevu
        flux = saisie?.flux
        spotting = saisie?.spotting == true
        recalculerPhase(reglagesActuels)
    }

    // MARK: - Saisie

    func definirRegles(_ valeur: Bool) { estRegles = valeur; enregistrer() }
    func definirSpotting(_ valeur: Bool) { spotting = valeur; enregistrer() }

    /// Une puce deja choisie, touchee de nouveau, se decoche (groupe de puces sans choix obligatoire).
    func basculerFlux(_ niveau: NiveauFlux) { flux = (flux == niveau) ? nil : niveau; enregistrer() }

    private func enregistrer() {
        guard peutEnregistrer, let cycle else { return }
        do {
            // Meme une saisie « tout decoche » est enregistree : c'est un choix explicite (Android).
            try cycle.enregistrer(JourCycle(jour: jour, estRegles: estRegles, flux: flux, spotting: spotting))
            erreur = nil
        } catch {
            erreur = "Impossible d'enregistrer le suivi du cycle. Réessaie dans un instant."
        }
        charger() // relit la base : verite unique, et la phase tient compte de la nouvelle saisie
    }

    private func recalculerPhase(_ reglagesActuels: ReglagesCycle) {
        guard reglagesActuels.estRenseigne, let cycle else { phase = nil; return }
        phase = calcul.phase(joursRegles: cycle.joursRegles(), cible: jour, reglages: reglagesActuels)
    }
}
