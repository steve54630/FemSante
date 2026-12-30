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
    private let journal: EntreesJournalSource?
    /// Android n'ecrit rien sans compte (`userId` vide) : on fait pareil.
    private let peutEnregistrer: Bool

    private(set) var estRegles = false
    private(set) var flux: NiveauFlux?
    private(set) var spotting = false
    /// Le jour est coche a cause de la prevision, pas d'une saisie.
    private(set) var previsionAffichee = false
    private(set) var phase: PhaseCycle?
    /// La journee du journal (`nil` : rien de saisi ce jour-la) et son resume.
    private(set) var entree: JourneeJournal?
    private(set) var resume: ResumeJour?
    var suppressionDemandee = false
    /// Message a montrer si l'enregistrement a echoue.
    var erreur: String?

    init(jour: JourCalendaire, cycle: CycleSource?, reglages: ReglagesCycleSource, calcul: CalculCycle,
         journal: EntreesJournalSource? = nil, peutEnregistrer: Bool) {
        self.jour = jour
        self.cycle = cycle
        self.reglages = reglages
        self.calcul = calcul
        self.journal = journal
        self.peutEnregistrer = peutEnregistrer
    }

    var titre: String { jour.titreLong }

    /// « Phase estimée : Menstruelle », masquee tant que le profil n'est pas renseigne ou si aucune phase n'a de sens.
    var libellePhase: String? { phase.map { "Phase estimée : \($0.libelleAffiche)" } }

    func charger() {
        entree = journal?.entree(le: jour)
        resume = entree.map(ResumeJour.init)
        let saisie = cycle?.jour(jour)
        let reglagesActuels = reglages.reglages()
        let prevu = saisie == nil && PrevisionsRegles.jours(cycle: cycle, reglages: reglagesActuels, calcul: calcul).contains(jour)
        previsionAffichee = prevu
        estRegles = saisie?.estRegles == true || prevu
        flux = saisie?.flux
        spotting = saisie?.spotting == true
        recalculerPhase(reglagesActuels)
    }

    /// « Pas de suivi le 03 décembre 2026 » (`day_no_tracking`, `dd MMMM yyyy` : jour sur deux chiffres, comme Android).
    var messageSansSuivi: String {
        let c = jour.composants
        return "Pas de suivi le \(String(format: "%02d", c.jour)) \(MoisCalendaire.noms[c.mois - 1]) \(c.annee)"
    }

    /// Supprime tout le journal du jour (le cycle du jour reste : c'est une autre table, comme sur Android).
    func supprimerEntree() {
        guard let entree, let journal else { return }
        do {
            try journal.supprimerEntree(id: entree.id)
            erreur = nil
        } catch {
            erreur = "Impossible de supprimer le suivi. Réessaie dans un instant."
        }
        charger()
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
