import XCTest
@testable import FemSante

@MainActor
final class CalendrierTests: XCTestCase {

    private func jour(_ iso: String) -> JourCalendaire { JourCalendaire(iso: iso)! }

    // MARK: - Qualite

    func testLaQualiteSuitLesSeuilsDAndroid() {
        XCTAssertEqual(QualiteJour(douleur: 0), .bonne)
        XCTAssertEqual(QualiteJour(douleur: 3), .bonne)
        XCTAssertEqual(QualiteJour(douleur: 4), .moyenne)
        XCTAssertEqual(QualiteJour(douleur: 6), .moyenne)
        XCTAssertEqual(QualiteJour(douleur: 7), .difficile)
        XCTAssertEqual(QualiteJour(douleur: 10), .difficile)
    }

    // MARK: - Mois

    func testLesMoisSeNormalisentEtSeNomment() {
        XCTAssertEqual(MoisCalendaire(annee: 2024, mois: 13), MoisCalendaire(annee: 2025, mois: 1))
        XCTAssertEqual(MoisCalendaire(annee: 2024, mois: 0), MoisCalendaire(annee: 2023, mois: 12))
        XCTAssertEqual(MoisCalendaire(annee: 2024, mois: 1).decaler(de: -13), MoisCalendaire(annee: 2022, mois: 12))
        XCTAssertEqual(MoisCalendaire(annee: 2024, mois: 3).titre, "Mars 2024")
        XCTAssertEqual(MoisCalendaire(annee: 2024, mois: 8).titre, "Août 2024")
        XCTAssertEqual(MoisCalendaire(annee: 2024, mois: 2).nombreDeJours, 29)
        XCTAssertEqual(MoisCalendaire(annee: 2023, mois: 2).nombreDeJours, 28)
        XCTAssertEqual(MoisCalendaire(annee: 2024, mois: 12).nombreDeJours, 31)
    }

    func testLeJourDeLaSemaineCommenceParLeLundi() {
        XCTAssertEqual(jour("2024-01-01").indiceSemaine, 0, "lundi")
        XCTAssertEqual(jour("2024-01-07").indiceSemaine, 6, "dimanche")
        XCTAssertEqual(jour("1970-01-01").indiceSemaine, 3, "jeudi")
        XCTAssertEqual(jour("1969-12-31").indiceSemaine, 2, "mercredi, avant 1970")
    }

    // MARK: - Grille

    private func grille(_ mois: MoisCalendaire, douleurs: [JourCalendaire: Int] = [:], reelles: Set<JourCalendaire> = [],
                        prevues: Set<JourCalendaire> = [], aujourdhui: JourCalendaire? = nil) -> [[CaseCalendrier]] {
        GrilleCalendrier.semaines(mois: mois, douleurs: douleurs, reglesReelles: reelles, reglesPrevues: prevues,
                                  aujourdhui: aujourdhui ?? jour("2000-01-01"))
    }

    func testLaGrilleOccupeLesLignesNecessaires() {
        XCTAssertEqual(grille(MoisCalendaire(annee: 2024, mois: 1)).count, 5, "janvier 2024 : du lundi 1er au mercredi 31")
        XCTAssertEqual(grille(MoisCalendaire(annee: 2021, mois: 2)).count, 4, "fevrier 2021 : 28 jours, du lundi 1er au dimanche 28")
        XCTAssertEqual(grille(MoisCalendaire(annee: 2024, mois: 6)).count, 5, "juin 2024 : du samedi 1er au dimanche 30")
        XCTAssertEqual(grille(MoisCalendaire(annee: 2024, mois: 9)).count, 6, "septembre 2024 commence un dimanche")
        for ligne in grille(MoisCalendaire(annee: 2024, mois: 9)) { XCTAssertEqual(ligne.count, 7) }
    }

    func testLaPremiereLigneCommenceLeLundiEtLesJoursVoisinsSontNeutres() {
        let mois = MoisCalendaire(annee: 2024, mois: 6)
        let semaines = grille(mois, douleurs: [jour("2024-05-31"): 9], reelles: [jour("2024-05-30")])
        XCTAssertEqual(semaines[0][0].jour, jour("2024-05-27"))
        XCTAssertEqual(semaines[0][0].indiceSemaine, 0)
        let veille = semaines[0][4] // vendredi 31 mai
        XCTAssertFalse(veille.dansLeMois)
        XCTAssertNil(veille.qualite, "un jour d'un autre mois n'est pas teinte")
        XCTAssertFalse(semaines[0][3].reglesReelles)
        XCTAssertEqual(semaines[0][5].jour, jour("2024-06-01"))
        XCTAssertTrue(semaines[0][5].dansLeMois)
        XCTAssertEqual(semaines.last?.last?.jour, jour("2024-06-30"), "juin finit un dimanche : aucun jour de juillet")
    }

    func testLesMarqueursEtLaTeinteSontPosesSurLesBonsJours() {
        let semaines = grille(MoisCalendaire(annee: 2024, mois: 3),
                              douleurs: [jour("2024-03-10"): 8, jour("2024-03-11"): 4, jour("2024-03-12"): 1],
                              reelles: [jour("2024-03-10")],
                              prevues: [jour("2024-03-10"), jour("2024-03-28")],
                              aujourdhui: jour("2024-03-12"))
        let cases = Dictionary(uniqueKeysWithValues: semaines.flatMap { $0 }.map { ($0.jour, $0) })
        XCTAssertEqual(cases[jour("2024-03-10")]?.qualite, .difficile)
        XCTAssertEqual(cases[jour("2024-03-11")]?.qualite, .moyenne)
        XCTAssertEqual(cases[jour("2024-03-12")]?.qualite, .bonne)
        XCTAssertNil(cases[jour("2024-03-13")]?.qualite)
        XCTAssertEqual(cases[jour("2024-03-10")]?.reglesReelles, true)
        XCTAssertEqual(cases[jour("2024-03-10")]?.reglesPrevues, false, "le reel l'emporte sur le prevu")
        XCTAssertEqual(cases[jour("2024-03-28")]?.reglesPrevues, true)
        XCTAssertEqual(cases[jour("2024-03-12")]?.estAujourdhui, true)
        XCTAssertEqual(cases[jour("2024-03-11")]?.estAujourdhui, false)
    }

    func testLaDescriptionVocaleDitLaQualiteEtLesRegles() {
        let semaines = grille(MoisCalendaire(annee: 2024, mois: 3),
                              douleurs: [jour("2024-03-12"): 8], reelles: [jour("2024-03-12")], prevues: [jour("2024-03-20")])
        let cases = Dictionary(uniqueKeysWithValues: semaines.flatMap { $0 }.map { ($0.jour, $0) })
        XCTAssertEqual(cases[jour("2024-03-12")]?.descriptionVocale, "12, journée difficile, règles")
        XCTAssertEqual(cases[jour("2024-03-20")]?.descriptionVocale, "20, règles prévues")
        XCTAssertEqual(cases[jour("2024-03-05")]?.descriptionVocale, "5")
    }

    // MARK: - ViewModel

    private struct CycleFixe: CycleSource {
        var reelles: Set<JourCalendaire> = []
        var saisis: Set<JourCalendaire> = []
        func joursRegles() -> Set<JourCalendaire> { reelles }
        func joursSaisis() -> Set<JourCalendaire> { saisis }
        func jour(_ jour: JourCalendaire) -> JourCycle? { nil }
        func enregistrer(_ jour: JourCycle) throws {}
        func supprimer(_ jour: JourCalendaire) throws {}
    }
    private struct JournalFixe: JournalSource { var valeurs: [JourCalendaire: Int] = [:]; func douleursParJour() -> [JourCalendaire: Int] { valeurs } }
    private struct ReglagesFixes: ReglagesCycleSource { func reglages() -> ReglagesCycle { ReglagesCycle(profil: .regulier, estRenseigne: true) }; func enregistrer(_ r: ReglagesCycle) {} }
    private struct CalculFixe: CalculCycle {
        let prevues: Set<JourCalendaire>
        func phase(joursRegles: Set<JourCalendaire>, cible: JourCalendaire, reglages: ReglagesCycle) -> PhaseCycle? { nil }
        func previsions(joursRegles: Set<JourCalendaire>, reglages: ReglagesCycle, horizon: Int) -> Set<JourCalendaire> { prevues }
    }

    private func viewModel(cycle: CycleSource? = CycleFixe(), journal: JournalSource? = JournalFixe(), prevues: Set<JourCalendaire> = []) -> CalendrierViewModel {
        CalendrierViewModel(cycle: cycle, journal: journal, reglages: ReglagesFixes(), calcul: CalculFixe(prevues: prevues),
                            aujourdhui: { JourCalendaire(iso: "2024-03-15")! })
    }

    func testLeViewModelCommenceAuMoisCourantEtNavigueSurUnAn() {
        let vm = viewModel()
        XCTAssertEqual(vm.titreDuMois, "Mars 2024")
        for _ in 0..<30 { vm.moisSuivant() }
        XCTAssertEqual(vm.titreDuMois, "Mars 2025", "borne a +12 mois")
        XCTAssertFalse(vm.peutAllerAuMoisSuivant)
        for _ in 0..<40 { vm.moisPrecedent() }
        XCTAssertEqual(vm.titreDuMois, "Mars 2023", "borne a -12 mois")
        XCTAssertFalse(vm.peutAllerAuMoisPrecedent)
    }

    func testToucherUnJourDUnAutreMoisChangeDeMois() {
        let vm = viewModel()
        vm.afficher(jour("2024-04-01"))
        XCTAssertEqual(vm.titreDuMois, "Avril 2024")
        vm.afficher(jour("2030-01-01"))
        XCTAssertEqual(vm.titreDuMois, "Avril 2024", "hors de l'etendue : ignore")
    }

    func testLesPrevisionsExcluentLesJoursDejaSaisis() {
        let vm = viewModel(cycle: CycleFixe(reelles: [jour("2024-03-01")], saisis: [jour("2024-03-01"), jour("2024-03-29")]),
                           prevues: [jour("2024-03-28"), jour("2024-03-29")])
        vm.rafraichir()
        XCTAssertEqual(vm.reglesReelles, [jour("2024-03-01")])
        XCTAssertEqual(vm.reglesPrevues, [jour("2024-03-28")], "le 29 est deja traite (decoche) : plus prevu")
    }

    func testSansBaseLeCalendrierReste_VideMaisUtilisable() {
        let vm = viewModel(cycle: nil, journal: nil)
        vm.rafraichir()
        XCTAssertTrue(vm.douleurs.isEmpty)
        XCTAssertEqual(vm.semaines.count, 5)
    }

    // MARK: - Journal (base chiffree)

    func testLeJournalRelitLaDouleurParJour() throws {
        let dossier = FileManager.default.temporaryDirectory.appending(path: "femsante-cal-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dossier, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: dossier) }
        let base = try BaseDonnees.ouvrirEtMigrer(dossier.appending(path: "t.db").path, Data(repeating: 7, count: 32))
        var calendrier = Calendar(identifier: .gregorian)
        calendrier.timeZone = TimeZone(identifier: "Europe/Paris")!

        let le10 = jour("2024-03-10"), le11 = jour("2024-03-11")
        try base.modifier("INSERT INTO `user` (login) VALUES ('a')")
        let utilisateur = String(base.derniereLigneInseree)
        for (jour, douleur) in [(le10, Int64?(8)), (le11, nil)] {
            try base.modifier("INSERT INTO daily_entry (user_id, date) VALUES (?, ?)",
                              [.texte(utilisateur), .entier(jour.millisMinuitLocal(calendrier: calendrier))])
            if let douleur {
                try base.modifier("INSERT INTO general_state (entry_id, is_tired, pain_level) VALUES (?, 0, ?)",
                                  [.entier(base.derniereLigneInseree), .entier(douleur)])
            }
        }
        // Une autre utilisatrice : jamais melangee.
        try base.modifier("INSERT INTO `user` (login) VALUES ('b')")
        let autre = String(base.derniereLigneInseree)
        try base.modifier("INSERT INTO daily_entry (user_id, date) VALUES (?, ?)", [.texte(autre), .entier(le10.millisMinuitLocal(calendrier: calendrier))])
        try base.modifier("INSERT INTO general_state (entry_id, is_tired, pain_level) VALUES (?, 0, 1)", [.entier(base.derniereLigneInseree)])

        let depot = JournalRepository(base: base, utilisateur: { utilisateur }, calendrier: calendrier)
        XCTAssertEqual(depot.douleursParJour(), [le10: 8], "le 11 n'a pas d'etat general : pas de teinte")
    }
}

private extension CaseCalendrier {
    var indiceSemaine: Int { jour.indiceSemaine }
}
