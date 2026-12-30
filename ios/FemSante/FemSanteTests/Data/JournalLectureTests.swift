import XCTest
import Shared
@testable import FemSante

/// Lecture d'une journee dans la base chiffree, suppression, et ecran de detail.
@MainActor
final class JournalLectureTests: XCTestCase {

    private func base() throws -> BaseChiffree {
        let dossier = FileManager.default.temporaryDirectory.appending(path: "femsante-jl-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dossier, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: dossier) }
        return try BaseDonnees.ouvrirEtMigrer(dossier.appending(path: "t.db").path, Data(repeating: 5, count: 32))
    }

    private var paris: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Paris")!; return c }
    private let jour = JourCalendaire(annee: 2024, mois: 3, jour: 10)

    /// Une journee complete, ecrite comme Android l'ecrit (colonnes et formats de `9.json`).
    @discardableResult
    private func ecrireJournee(_ base: BaseChiffree, utilisateur: String, jour: JourCalendaire, douleurParZone: String = "BASSIN:7,TETE:3") throws -> Int64 {
        // `daily_entry.user_id` reference `user.id` : l'utilisatrice doit exister (cle etrangere activee).
        try base.modifier("INSERT OR IGNORE INTO `user` (id, login) VALUES (?, ?)", [.entier(Int64(utilisateur)!), .texte("utilisatrice-\(utilisateur)")])
        try base.modifier("INSERT INTO daily_entry (user_id, date) VALUES (?, ?)", [.texte(utilisateur), .entier(jour.millisMinuitLocal(calendrier: paris))])
        let id = base.derniereLigneInseree
        try base.modifier("INSERT INTO general_state (entry_id, is_tired, pain_level, bed_time, wake_time) VALUES (?, 1, 7, 1380, 420)", [.entier(id)])
        try base.modifier("INSERT INTO psychological_state (day_quality, entry_id, causes, autres, gratitude) VALUES ('MAUVAISE', ?, 'STRESS,AUTRE', 'Dispute', 'Merci')", [.entier(id)])
        try base.modifier("""
            INSERT INTO symptom_state (entry_id, pain_zone, nausea, others, has_constipation, has_diarrhea, bristol_type, pain_by_zone)
            VALUES (?, '', 1, 'Notes', 0, 1, 'TYPE_6', ?)
            """, [.entier(id), .texte(douleurParZone)])
        try base.modifier("INSERT INTO context_state (entry_id, physical_activity, activity_detail, medecine_taken, medication_list, diet_morning) VALUES (?, 'MARCHE', '20 min', 1, 'Doliprane', 'Porridge')", [.entier(id)])
        try base.modifier("INSERT INTO body_measurement (entry_id, weight, waist) VALUES (?, 60.5, 70)", [.entier(id)])
        return id
    }

    func testUneJourneeEcriteCommeAndroidEstRelueEtResumee() throws {
        let base = try base()
        try ecrireJournee(base, utilisateur: "1", jour: jour)
        let depot = JournalRepository(base: base, utilisateur: { "1" }, calendrier: paris)

        let entree = try XCTUnwrap(depot.entree(le: jour))
        XCTAssertEqual(entree.general, EtatGeneral(estFatiguee: true, douleur: 7, coucherMinutes: 1380, leverMinutes: 420))
        XCTAssertEqual(entree.psychologique?.humeur.name, "MAUVAISE")
        XCTAssertEqual(entree.psychologique?.causes.map(\.name), ["STRESS", "AUTRE"])
        XCTAssertEqual(entree.symptomes?.bristol, .type6)
        XCTAssertEqual(entree.contexte?.activite?.name, "MARCHE")
        XCTAssertEqual(entree.mesures, MesuresCorporelles(poidsKg: 60.5, tailleCm: 70))

        let resume = ResumeJour(entree)
        XCTAssertEqual(resume.sections.map(\.titre), ["Corps & douleur", "Moral & sommeil", "Mode de vie", "Mesures"])
        XCTAssertEqual(resume.sections[0].lignes, ["Douleur : Bassin 7 · Tête 3", "Nausées : oui", "Transit : diarrhée (type 6 : morceaux pâteux, bords irréguliers)", "Notes : Notes"])
        XCTAssertEqual(resume.sections[1].lignes, ["Moral : Mauvaise", "Causes : Stress, Dispute", "Fatigue : oui", "Sommeil : 8 h 00 (23:00 → 07:00)", "Gratitude : Merci"])
        XCTAssertEqual(resume.sections[2].lignes, ["Activité : Marche (20 min)", "Traitement : oui (Doliprane)", "Matin : Porridge"])
        XCTAssertEqual(resume.sections[3].lignes, ["Poids 60.5 kg · Taille 70 cm"])
    }

    func testUnEtatAbsentResteAbsent() throws {
        let base = try base()
        try base.modifier("INSERT INTO `user` (login) VALUES ('a')")
        try base.modifier("INSERT INTO daily_entry (user_id, date) VALUES ('1', ?)", [.entier(jour.millisMinuitLocal(calendrier: paris))])
        let entree = try XCTUnwrap(JournalRepository(base: base, utilisateur: { "1" }, calendrier: paris).entree(le: jour))
        XCTAssertNil(entree.general); XCTAssertNil(entree.psychologique); XCTAssertNil(entree.symptomes)
        XCTAssertNil(entree.contexte); XCTAssertNil(entree.mesures)
    }

    func testPasDeJourneePasDEntree_etChaqueUtilisatriceVoitLaSienne() throws {
        let base = try base()
        try ecrireJournee(base, utilisateur: "1", jour: jour)
        try base.modifier("INSERT INTO `user` (login) VALUES ('b')")
        XCTAssertNil(JournalRepository(base: base, utilisateur: { "2" }, calendrier: paris).entree(le: jour))
        XCTAssertNil(JournalRepository(base: base, utilisateur: { "1" }, calendrier: paris).entree(le: jour.ajouter(jours: 1)))
        XCTAssertNotNil(JournalRepository(base: base, utilisateur: { "1" }, calendrier: paris).entree(le: jour))
    }

    func testLaLectureTolereLesDonneesInconnues() {
        let lues = JournalRepository.douleurParZone("BASSIN:7,INCONNUE:4,TETE:99,TETE:0,seins,LOMBAIRES:x,JAMBES:2,")
        XCTAssertEqual(lues.map { "\($0.zone.name):\($0.niveau)" }, ["BASSIN:7", "JAMBES:2"], "zones inconnues, niveaux hors 1-10 et morceaux mal formes ignores")
        XCTAssertTrue(JournalRepository.douleurParZone("").isEmpty)
        XCTAssertTrue(JournalRepository.douleurParZone(nil).isEmpty)
    }

    func testLaSuppressionEfface_laJourneeEtSesEtatsMaisPasLeCycle() throws {
        let base = try base()
        let id = try ecrireJournee(base, utilisateur: "1", jour: jour)
        try CycleRepository(base: base, utilisateur: { "1" }, calendrier: paris).enregistrer(JourCycle(jour: jour, estRegles: true))
        let depot = JournalRepository(base: base, utilisateur: { "1" }, calendrier: paris)

        try depot.supprimerEntree(id: id)
        XCTAssertNil(depot.entree(le: jour))
        for table in ["general_state", "psychological_state", "symptom_state", "context_state", "body_measurement"] {
            XCTAssertTrue(try base.lignes("SELECT * FROM \(table)").isEmpty, "\(table) efface en cascade")
        }
        XCTAssertEqual(CycleRepository(base: base, utilisateur: { "1" }, calendrier: paris).joursRegles(), [jour], "le cycle du jour reste")
    }

    func testUneAutreUtilisatriceNePeutPasSupprimerMaJournee() throws {
        let base = try base()
        let id = try ecrireJournee(base, utilisateur: "1", jour: jour)
        try base.modifier("INSERT INTO `user` (login) VALUES ('b')")
        try JournalRepository(base: base, utilisateur: { "2" }, calendrier: paris).supprimerEntree(id: id)
        XCTAssertNotNil(JournalRepository(base: base, utilisateur: { "1" }, calendrier: paris).entree(le: jour))
    }

    // MARK: - Detail du jour

    private final class JournalMemoire: EntreesJournalSource {
        var entrees: [JourCalendaire: JourneeJournal] = [:]
        var echec = false
        func entree(le jour: JourCalendaire) -> JourneeJournal? { entrees[jour] }
        func supprimerEntree(id: Int64) throws {
            if echec { throw ErreurBase.requete("boum") }
            entrees = entrees.filter { $0.value.id != id }
        }
    }
    private struct Reglages: ReglagesCycleSource { func reglages() -> ReglagesCycle { ReglagesCycle() }; func enregistrer(_ r: ReglagesCycle) {} }
    private struct CalculVide: CalculCycle {
        func phase(joursRegles: Set<JourCalendaire>, cible: JourCalendaire, reglages: ReglagesCycle) -> PhaseCycle? { nil }
        func previsions(joursRegles: Set<JourCalendaire>, reglages: ReglagesCycle, horizon: Int) -> Set<JourCalendaire> { [] }
    }

    private func vm(_ journal: JournalMemoire) -> DetailJourViewModel {
        let v = DetailJourViewModel(jour: jour, cycle: nil, reglages: Reglages(), calcul: CalculVide(), journal: journal, peutEnregistrer: true)
        v.charger()
        return v
    }

    func testLeDetailAfficheLeResumeOuLeMessageSansSuivi() {
        let journal = JournalMemoire()
        let v = vm(journal)
        XCTAssertNil(v.resume)
        XCTAssertEqual(v.messageSansSuivi, "Pas de suivi le 10 mars 2024")
        journal.entrees[jour] = JourneeJournal(id: 4, jour: jour, general: EtatGeneral(douleur: 2))
        v.charger()
        XCTAssertNotNil(v.resume)
    }

    func testLeMessageSansSuiviMetUnZeroDevantLeJourSurUnChiffre() {
        let v = DetailJourViewModel(jour: JourCalendaire(annee: 2026, mois: 12, jour: 3), cycle: nil, reglages: Reglages(), calcul: CalculVide(), peutEnregistrer: true)
        XCTAssertEqual(v.messageSansSuivi, "Pas de suivi le 03 décembre 2026", "format dd MMMM yyyy d'Android")
    }

    func testSupprimerVideLeResumeEtUnEchecEstSignale() {
        let journal = JournalMemoire()
        journal.entrees[jour] = JourneeJournal(id: 4, jour: jour)
        let v = vm(journal)
        journal.echec = true
        v.supprimerEntree()
        XCTAssertNotNil(v.erreur); XCTAssertNotNil(v.resume, "echec : la journee est toujours la")
        journal.echec = false
        v.supprimerEntree()
        XCTAssertNil(v.erreur); XCTAssertNil(v.resume)
    }
}
