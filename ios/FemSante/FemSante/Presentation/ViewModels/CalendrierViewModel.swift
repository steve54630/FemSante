import Foundation
import Observation

/// Etat de la grille du calendrier (`CalendarViewModel` + `CalendarFragment`, Android).
/// Les donnees (douleurs, regles reelles, regles prevues) sont relues a chaque `rafraichir()` : au retour sur
/// l'onglet, comme `onResume` cote Android, car le previsionnel depend aussi des reglages.
@MainActor @Observable
final class CalendrierViewModel {
    /// Android navigue sur un an avant et un an apres le mois courant.
    static let etendueEnMois = 12

    private let cycle: CycleSource?
    private let journal: JournalSource?
    private let reglages: ReglagesCycleSource
    private let calcul: CalculCycle
    private let invitation: InvitationCycleSource?
    private let aujourdhui: () -> JourCalendaire

    private(set) var moisAffiche: MoisCalendaire
    private(set) var douleurs: [JourCalendaire: Int] = [:]
    private(set) var reglesReelles: Set<JourCalendaire> = []
    private(set) var reglesPrevues: Set<JourCalendaire> = []
    /// L'invitation a renseigner son cycle est a l'ecran.
    var invitationVisible = false

    init(cycle: CycleSource?, journal: JournalSource?, reglages: ReglagesCycleSource, calcul: CalculCycle,
         invitation: InvitationCycleSource? = nil,
         aujourdhui: @escaping () -> JourCalendaire = { .aujourdhui() }) {
        self.cycle = cycle
        self.journal = journal
        self.reglages = reglages
        self.calcul = calcul
        self.invitation = invitation
        self.aujourdhui = aujourdhui
        moisAffiche = MoisCalendaire(aujourdhui())
    }

    var titreDuMois: String { moisAffiche.titre }

    var semaines: [[CaseCalendrier]] {
        GrilleCalendrier.semaines(mois: moisAffiche, douleurs: douleurs, reglesReelles: reglesReelles,
                                  reglesPrevues: reglesPrevues, aujourdhui: aujourdhui())
    }

    // MARK: - Navigation

    private var moisCourant: MoisCalendaire { MoisCalendaire(aujourdhui()) }
    var peutAllerAuMoisPrecedent: Bool { moisAffiche > moisCourant.decaler(de: -Self.etendueEnMois) }
    var peutAllerAuMoisSuivant: Bool { moisAffiche < moisCourant.decaler(de: Self.etendueEnMois) }

    func moisPrecedent() { if peutAllerAuMoisPrecedent { moisAffiche = moisAffiche.precedent } }
    func moisSuivant() { if peutAllerAuMoisSuivant { moisAffiche = moisAffiche.suivant } }

    /// Toucher un jour d'un autre mois ramene a ce mois (Android).
    func afficher(_ jour: JourCalendaire) {
        let mois = MoisCalendaire(jour)
        if mois >= moisCourant.decaler(de: -Self.etendueEnMois), mois <= moisCourant.decaler(de: Self.etendueEnMois) {
            moisAffiche = mois
        }
    }

    // MARK: - Invitation

    /// A l'ouverture de l'onglet : propose une seule fois de renseigner son cycle, tant que le profil est vide
    /// (`promptCycleProfileIfNeeded`, Android). Marquee « vue » des l'affichage, qu'elle soit acceptee ou non.
    func proposerInvitationSiBesoin() {
        guard let invitation, !reglages.reglages().estRenseigne, !invitation.invitationDejaVue() else { return }
        invitation.marquerInvitationVue()
        invitationVisible = true
    }

    // MARK: - Donnees

    func rafraichir() {
        douleurs = journal?.douleursParJour() ?? [:]
        let reelles = cycle?.joursRegles() ?? []
        reglesReelles = reelles
        reglesPrevues = PrevisionsRegles.jours(cycle: cycle, reglages: reglages.reglages(), calcul: calcul)
    }
}
