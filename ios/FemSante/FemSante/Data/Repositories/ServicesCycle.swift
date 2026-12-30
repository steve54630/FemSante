import Foundation
import Observation
import os

/// Ouvre la base chiffree a la premiere utilisation et en tire les depots du suivi de cycle. Un seul point
/// de composition : les ecrans demandent ici la phase ou les jours, jamais la base.
@MainActor @Observable
final class ServicesCycle {
    private static let journal = Logger(subsystem: "fr.femsante.app", category: "cycle")

    @ObservationIgnored private let session: SessionStore
    @ObservationIgnored private var ouverture: BaseDonnees.Ouverture?
    @ObservationIgnored private var echecOuverture = false
    @ObservationIgnored private var identifiantEnCache: (login: String, id: String)?

    private let trousseauReglages = TrousseauReglagesCycle()
    var reglages: ReglagesCycleSource { trousseauReglages }
    var invitation: InvitationCycleSource { trousseauReglages }
    let calcul: CalculCycle = CalculCycleKotlin()
    /// L'annonce a montrer quand la base d'avant etait illisible.
    @ObservationIgnored let annonceBase = AnnonceBaseReinitialisee()

    init(session: SessionStore) { self.session = session }

    /// `nil` si la base n'a pas pu etre ouverte : l'appli continue sans suivi plutot que de s'arreter.
    private var base: BaseChiffree? {
        if let ouverture { return ouverture.base }
        guard !echecOuverture else { return nil }
        do {
            let ouverte = try BaseDonnees.ouvrir(dossier: BaseDonnees.dossier())
            ouverture = ouverte
            if ouverte.reinitialisee { annonceBase.signaler() }
            return ouverte.base
        } catch {
            echecOuverture = true
            Self.journal.error("base inaccessible : \(String(describing: error))")
            return nil
        }
    }

    /// La base d'avant etait illisible (cle perdue) : une base neuve l'a remplacee.
    var baseReinitialisee: Bool { _ = base; return ouverture?.reinitialisee ?? false }

    /// Comme Android, rien n'est ecrit sans compte connecte.
    var peutEnregistrer: Bool { !(session.compte?.email ?? "").isEmpty }

    /// Le depot de cycle de la personne connectee, ou `nil` si la base est inaccessible.
    var cycle: CycleSource? {
        guard let base else { return nil }
        return CycleRepository(base: base, utilisateur: { [weak self] in self?.identifiantUtilisateur(base) ?? "" })
    }

    /// Le journal de la personne connectee, ou `nil` si la base est inaccessible.
    var journal: JournalSource? {
        guard let base else { return nil }
        return JournalRepository(base: base, utilisateur: { [weak self] in self?.identifiantUtilisateur(base) ?? "" })
    }

    /// Les journees du journal (resume, suppression) de la personne connectee.
    var entreesJournal: EntreesJournalSource? {
        guard let base else { return nil }
        return JournalRepository(base: base, utilisateur: { [weak self] in self?.identifiantUtilisateur(base) ?? "" })
    }

    /// L'ecriture des journees du journal de la personne connectee.
    var saisieJournal: SaisieJournalSource? {
        guard let base else { return nil }
        return JournalRepository(base: base, utilisateur: { [weak self] in self?.identifiantUtilisateur(base) ?? "" })
    }

    /// Les donnees du recap medical de la personne connectee.
    var recap: RecapSource? {
        guard let base else { return nil }
        let utilisateur: () -> String = { [weak self] in self?.identifiantUtilisateur(base) ?? "" }
        return RecapRepository(journal: JournalRepository(base: base, utilisateur: utilisateur),
                               cycle: CycleRepository(base: base, utilisateur: utilisateur))
    }

    /// L'historique des mesures de la personne connectee.
    var historiqueMesures: HistoriqueMesuresSource? {
        guard let base else { return nil }
        return JournalRepository(base: base, utilisateur: { [weak self] in self?.identifiantUtilisateur(base) ?? "" })
    }

    /// Phase du cycle aujourd'hui, pour « Ma phase » des recettes. `nil` : aucune phase a proposer.
    func phaseActuelle() -> PhaseCycle? {
        guard let cycle else { return nil }
        return PhaseCycleActuelle(cycle: cycle, reglages: reglages, calcul: calcul).phase()
    }

    /// Suppression de compte : la base et sa cle disparaissent, et les reglages avec.
    func toutEffacer() {
        ouverture = nil
        echecOuverture = false
        identifiantEnCache = nil
        if let dossier = try? BaseDonnees.dossier() { BaseDonnees.effacerTout(dossier: dossier) }
        TrousseauReglagesCycle().effacer()
        annonceBase.marquerVue() // plus de donnees, plus rien a annoncer
    }

    private func identifiantUtilisateur(_ base: BaseChiffree) -> String {
        guard let login = session.compte?.email, !login.isEmpty else { return "" } // comme Android sans compte
        if let enCache = identifiantEnCache, enCache.login == login { return enCache.id }
        guard let id = try? UtilisateurRepository(base: base).identifiant(pour: login) else { return "" }
        identifiantEnCache = (login, id)
        return id
    }
}
