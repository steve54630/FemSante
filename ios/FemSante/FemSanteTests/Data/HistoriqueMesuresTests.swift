import XCTest
@testable import FemSante

/// Lecture de l'historique des mesures dans la base chiffree. Chaque test a sa propre base temporaire.
@MainActor
final class HistoriqueMesuresTests: XCTestCase {

    private func depot(_ utilisatrice: String = "1", base existante: BaseChiffree? = nil) throws -> (JournalRepository, BaseChiffree) {
        let base: BaseChiffree
        if let existante { base = existante } else {
            let dossier = FileManager.default.temporaryDirectory.appending(path: "femsante-histo-\(UUID().uuidString)")
            try FileManager.default.createDirectory(at: dossier, withIntermediateDirectories: true)
            addTeardownBlock { try? FileManager.default.removeItem(at: dossier) }
            base = try BaseDonnees.ouvrirEtMigrer(dossier.appending(path: "t.db").path, Data(repeating: 4, count: 32))
            try base.modifier("INSERT INTO `user` (login) VALUES ('a')")
            try base.modifier("INSERT INTO `user` (login) VALUES ('b')")
        }
        var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "Europe/Paris")!
        return (JournalRepository(base: base, utilisateur: { utilisatrice }, calendrier: cal), base)
    }

    private func saisir(_ depot: JournalRepository, _ jour: JourCalendaire, _ mesures: MesuresCorporelles) throws {
        var b = BrouillonJournee(); b.definirMesures(mesures)
        try depot.enregistrer(b, le: jour, id: nil)
    }

    func testPasDeJourneePasDHistorique() throws {
        XCTAssertTrue(try depot().0.historiqueMesures().isEmpty)
    }

    func testLHistoriqueEstChronologiqueEtRelitLesValeurs() throws {
        let (d, _) = try depot()
        try saisir(d, JourCalendaire(annee: 2026, mois: 11, jour: 6), MesuresCorporelles(poidsKg: 61.8, tailleCm: 72.5))
        try saisir(d, JourCalendaire(annee: 2026, mois: 10, jour: 2), MesuresCorporelles(poidsKg: 63))
        let histo = d.historiqueMesures()
        XCTAssertEqual(histo.map(\.jour), [JourCalendaire(annee: 2026, mois: 10, jour: 2), JourCalendaire(annee: 2026, mois: 11, jour: 6)])
        XCTAssertEqual(histo[0].mesures, MesuresCorporelles(poidsKg: 63))
        XCTAssertEqual(histo[1].mesures, MesuresCorporelles(poidsKg: 61.8, tailleCm: 72.5))
    }

    func testUneJourneeSansMesureDonneUneLigneVide() throws {
        let (d, _) = try depot()
        try saisir(d, JourCalendaire(annee: 2026, mois: 10, jour: 2), MesuresCorporelles())
        XCTAssertEqual(d.historiqueMesures().first?.mesures, MesuresCorporelles())
        XCTAssertTrue(EvolutionMesures.serie(.poids, dans: d.historiqueMesures()).isEmpty, "rien a tracer")
    }

    func testChaqueUtilisatriceNeVoitQueSesMesures() throws {
        let (d1, base) = try depot("1")
        let (d2, _) = try depot("2", base: base)
        try saisir(d1, JourCalendaire(annee: 2026, mois: 10, jour: 2), MesuresCorporelles(poidsKg: 63))
        try saisir(d2, JourCalendaire(annee: 2026, mois: 10, jour: 2), MesuresCorporelles(poidsKg: 80))
        XCTAssertEqual(d1.historiqueMesures().first?.mesures.poidsKg, 63)
        XCTAssertEqual(d2.historiqueMesures().first?.mesures.poidsKg, 80)
    }

    func testSupprimerLaJourneeRetireSesMesures() throws {
        let (d, _) = try depot()
        let id = try d.enregistrer({ var b = BrouillonJournee(); b.definirMesures(MesuresCorporelles(poidsKg: 63)); return b }(),
                                   le: JourCalendaire(annee: 2026, mois: 10, jour: 2), id: nil)
        try d.supprimerEntree(id: id)
        XCTAssertTrue(d.historiqueMesures().isEmpty)
    }
}
