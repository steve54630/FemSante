import XCTest
import Shared
@testable import FemSante

/// Ecriture d'une journee dans la base chiffree. Chaque test a sa propre base temporaire (aucun lien avec l'appli).
@MainActor
final class SaisieJournalTests: XCTestCase {

    private func base() throws -> BaseChiffree {
        let dossier = FileManager.default.temporaryDirectory.appending(path: "femsante-saisie-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dossier, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: dossier) }
        let base = try BaseDonnees.ouvrirEtMigrer(dossier.appending(path: "t.db").path, Data(repeating: 9, count: 32))
        try base.modifier("INSERT INTO `user` (login) VALUES ('a')")
        try base.modifier("INSERT INTO `user` (login) VALUES ('b')")
        return base
    }

    private var paris: Calendar { var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Paris")!; return c }
    private let jour = JourCalendaire(annee: 2024, mois: 3, jour: 10)
    private func depot(_ base: BaseChiffree, _ utilisatrice: String = "1") -> JournalRepository {
        JournalRepository(base: base, utilisateur: { utilisatrice }, calendrier: paris)
    }
    private func compter(_ base: BaseChiffree, _ table: String) throws -> Int {
        Int(try base.lignes("SELECT count(*) AS n FROM \(table)").first?["n"]?.entier ?? -1)
    }

    private func brouillonComplet() -> BrouillonJournee {
        var b = BrouillonJournee()
        b.definirDouleurParZone([(.tete, 3), (.bassin, 8)])
        b.definirExtrasSymptomes(nausees: true, constipation: false, diarrhee: true, bristol: .type6, notes: "Ballonnements")
        b.definirMoral(humeur: .mauvaise, causes: [.stress, .autre], autres: "Dispute")
        b.definirFatigue(true); b.definirSommeil(coucherMinutes: 23 * 60, leverMinutes: 7 * 60); b.definirGratitude("Merci")
        b.definirContexte(activite: .marche, detail: "20 min", medicamentPris: true, medicaments: "Doliprane", repasMatin: "Porridge", repasMidi: nil, repasSoir: nil)
        b.definirMesures(MesuresCorporelles(poidsKg: 60.5, tailleCm: 70))
        return b
    }

    func testUneJourneeEcriteEstRelueIdentique() throws {
        let base = try base(); let depot = depot(base)
        let id = try depot.enregistrer(brouillonComplet(), le: jour, id: nil)

        let relue = try XCTUnwrap(depot.entree(le: jour))
        XCTAssertEqual(relue.id, id)
        XCTAssertEqual(relue.general, EtatGeneral(estFatiguee: true, douleur: 8, coucherMinutes: 1380, leverMinutes: 420))
        XCTAssertEqual(relue.psychologique?.humeur.name, "MAUVAISE")
        XCTAssertEqual(relue.psychologique?.causes.map(\.name), ["STRESS", "AUTRE"])
        XCTAssertEqual(relue.psychologique?.autres, "Dispute"); XCTAssertEqual(relue.psychologique?.gratitude, "Merci")
        XCTAssertEqual(relue.symptomes?.douleurParZone.map { "\($0.zone.name):\($0.niveau)" }, ["TETE:3", "BASSIN:8"])
        XCTAssertEqual(relue.symptomes?.zones.map(\.name), ["TETE", "BASSIN"])
        XCTAssertEqual(relue.symptomes?.bristol, .type6); XCTAssertEqual(relue.symptomes?.diarrhee, true); XCTAssertEqual(relue.symptomes?.nausees, true)
        XCTAssertEqual(relue.contexte, EtatContexte(activite: .marche, detailActivite: "20 min", medicamentPris: true, medicaments: "Doliprane", repasMatin: "Porridge"))
        XCTAssertEqual(relue.mesures, MesuresCorporelles(poidsKg: 60.5, tailleCm: 70))
    }

    func testUneSaisieNonTouchee_ecritQuandMemeLesCinqEtats() throws {
        let base = try base()
        try depot(base).enregistrer(BrouillonJournee(), le: jour, id: nil)
        for table in ["daily_entry", "general_state", "psychological_state", "symptom_state", "context_state", "body_measurement"] {
            XCTAssertEqual(try compter(base, table), 1, table)
        }
        let relue = try XCTUnwrap(depot(base).entree(le: jour))
        XCTAssertEqual(relue.psychologique?.humeur.name, "MOYENNE")
        XCTAssertEqual(relue.contexte?.activite?.name, "REPOS")
        XCTAssertEqual(ResumeJour(relue).sections.count, 3, "mesures toutes vides : pas de carte Mesures")
    }

    func testLaDouleurEcriteColoreLeCalendrier() throws {
        let base = try base(); let depot = depot(base)
        try depot.enregistrer(brouillonComplet(), le: jour, id: nil)
        XCTAssertEqual(depot.douleursParJour(), [jour: 8])
    }

    func testCreerUneJourneeDejaSaisieLaRemplace() throws {
        let base = try base(); let depot = depot(base)
        try depot.enregistrer(brouillonComplet(), le: jour, id: nil)
        var autre = BrouillonJournee(); autre.definirMesures(MesuresCorporelles(poidsKg: 58))
        let nouveau = try depot.enregistrer(autre, le: jour, id: nil)

        XCTAssertEqual(try compter(base, "daily_entry"), 1)
        for table in ["general_state", "psychological_state", "symptom_state", "context_state", "body_measurement"] {
            XCTAssertEqual(try compter(base, table), 1, "\(table) : pas d'etat orphelin")
        }
        let relue = try XCTUnwrap(depot.entree(le: jour))
        XCTAssertEqual(relue.id, nouveau)
        XCTAssertEqual(relue.mesures?.poidsKg, 58)
        XCTAssertEqual(relue.general?.douleur, 0, "l'ancienne douleur n'est pas restee")
    }

    func testModifierMetAJourLaMemeJournee() throws {
        let base = try base(); let depot = depot(base)
        let id = try depot.enregistrer(brouillonComplet(), le: jour, id: nil)
        var modifie = BrouillonJournee(try XCTUnwrap(depot.entree(le: jour)))
        modifie.definirDouleurParZone([(.seins, 4)])
        modifie.definirMesures(MesuresCorporelles(poidsKg: 59))

        XCTAssertEqual(try depot.enregistrer(modifie, le: jour, id: id), id, "meme identifiant")
        XCTAssertEqual(try compter(base, "daily_entry"), 1)
        XCTAssertEqual(try compter(base, "general_state"), 1)
        let relue = try XCTUnwrap(depot.entree(le: jour))
        XCTAssertEqual(relue.general?.douleur, 4)
        XCTAssertEqual(relue.symptomes?.zones.map(\.name), ["SEINS"])
        XCTAssertEqual(relue.mesures?.poidsKg, 59)
        XCTAssertEqual(relue.psychologique?.gratitude, "Merci", "ce qu'on n'a pas touche est conserve")
    }

    func testModifierUneJourneeInconnueOuD_uneAutreEstRefuse() throws {
        let base = try base()
        let id = try depot(base).enregistrer(brouillonComplet(), le: jour, id: nil)
        XCTAssertThrowsError(try depot(base).enregistrer(BrouillonJournee(), le: jour, id: 999))
        XCTAssertThrowsError(try depot(base, "2").enregistrer(BrouillonJournee(), le: jour, id: id), "journee d'une autre utilisatrice")
        XCTAssertEqual(try depot(base).entree(le: jour)?.general?.douleur, 8, "rien n'a ete ecrase")
        XCTAssertEqual(try compter(base, "general_state"), 1)
    }

    func testUneErreurEnCoursDEcritureNEcritRien() throws {
        let base = try base()
        try base.executer("DROP TABLE body_measurement") // derniere table ecrite : tout le reste doit etre annule
        XCTAssertThrowsError(try depot(base).enregistrer(brouillonComplet(), le: jour, id: nil))
        for table in ["daily_entry", "general_state", "psychological_state", "symptom_state", "context_state"] {
            XCTAssertEqual(try compter(base, table), 0, "\(table) : transaction annulee")
        }
    }

    func testChaqueUtilisatriceEcritChezElle() throws {
        let base = try base()
        try depot(base, "1").enregistrer(brouillonComplet(), le: jour, id: nil)
        try depot(base, "2").enregistrer(BrouillonJournee(), le: jour, id: nil)
        XCTAssertEqual(try compter(base, "daily_entry"), 2, "meme jour, deux utilisatrices : deux journees")
        XCTAssertEqual(try depot(base, "1").entree(le: jour)?.general?.douleur, 8)
        XCTAssertEqual(try depot(base, "2").entree(le: jour)?.general?.douleur, 0)
    }

    func testLesJoursDeChangementDHeureSontEcritsEtRelusAuBonJour() throws {
        let base = try base(); let depot = depot(base)
        let printemps = JourCalendaire(annee: 2024, mois: 3, jour: 31)
        let automne = JourCalendaire(annee: 2024, mois: 10, jour: 27)
        try depot.enregistrer(BrouillonJournee(), le: printemps, id: nil)
        try depot.enregistrer(BrouillonJournee(), le: automne, id: nil)
        XCTAssertNotNil(depot.entree(le: printemps)); XCTAssertNotNil(depot.entree(le: automne))
        XCTAssertNil(depot.entree(le: printemps.ajouter(jours: 1)))
        XCTAssertEqual(try base.lignes("SELECT date FROM daily_entry WHERE id = 1").first?["date"]?.entier, 1_711_839_600_000, "minuit local, comme Android")
    }
}
