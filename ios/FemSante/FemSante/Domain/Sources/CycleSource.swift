import Foundation

/// Les jours de cycle saisis par l'utilisatrice (`CycleRepository`, Android).
protocol CycleSource {
    func joursRegles() -> Set<JourCalendaire>
    /// Tous les jours saisis (regles ou non) : un jour deja traite ne doit plus apparaitre comme prevu.
    func joursSaisis() -> Set<JourCalendaire>
    func jour(_ jour: JourCalendaire) -> JourCycle?
    func enregistrer(_ jour: JourCycle) throws
    func supprimer(_ jour: JourCalendaire) throws
}

protocol ReglagesCycleSource {
    func reglages() -> ReglagesCycle
    func enregistrer(_ reglages: ReglagesCycle)
}

/// L'invitation a renseigner son cycle n'est montree qu'une fois (`hasSeenCyclePrompt`, Android).
protocol InvitationCycleSource {
    func invitationDejaVue() -> Bool
    func marquerInvitationVue()
}

/// Calcul de la phase et prevision des regles. Une seule implementation : le code Kotlin de `:shared`,
/// le meme qu'Android (`Data/Interop/CalculCycleKotlin`). Un protocole ici pour tester sans Kotlin.
protocol CalculCycle {
    func phase(joursRegles: Set<JourCalendaire>, cible: JourCalendaire, reglages: ReglagesCycle) -> PhaseCycle?
    func previsions(joursRegles: Set<JourCalendaire>, reglages: ReglagesCycle, horizon: Int) -> Set<JourCalendaire>
}

/// Ce que le journal apporte a la grille du calendrier (`DailyRepository.observeCalendarStatus`, Android).
protocol JournalSource {
    /// Douleur (0 a 10) de chaque jour ayant une saisie « general ».
    func douleursParJour() -> [JourCalendaire: Int]
}

/// Lecture et suppression d'une journee du journal (`DailyRepository.observeDailyEntry` / `deleteEntry`, Android).
protocol EntreesJournalSource {
    func entree(le jour: JourCalendaire) -> JourneeJournal?
    /// Supprime la journee et, en cascade, tous ses etats.
    func supprimerEntree(id: Int64) throws
}

/// Lecture du journal et du cycle sur une periode, pour le recap medical
/// (`getEntriesBetween` et `getCycleDaysBetween`, Android). Bornes incluses.
protocol RecapSource {
    func donnees(du debut: JourCalendaire, au fin: JourCalendaire) -> DonneesRecap
}

/// Historique des mesures (`DailyRepository.getMeasurementHistory`, Android), du plus ancien au plus recent.
protocol HistoriqueMesuresSource {
    func historiqueMesures() -> [MesuresDuJour]
}

/// Ecriture d'une journee du journal (`DailyRepository.saveCompleteEntry` / `updateCompleteEntry`, Android).
protocol SaisieJournalSource {
    /// Cree la journee (ou remplace celle du meme jour) si `id` est `nil`, sinon met a jour la journee `id`. Tout ou
    /// rien : une erreur n'ecrit rien. Renvoie l'identifiant de la journee.
    @discardableResult
    func enregistrer(_ brouillon: BrouillonJournee, le jour: JourCalendaire, id: Int64?) throws -> Int64
}
