import XCTest
import Shared
@testable import FemSante

/// « Pour toi » sur la vraie saisie : conversion de la journee, lecture du jour et recommandations de bout en bout
/// (base temporaire, vrai moteur partage). Rien n'est lu dans l'appli reelle.
@MainActor
final class PourToiReelTests: XCTestCase {

    private func jour(_ m: Int, _ d: Int) -> JourCalendaire { JourCalendaire(annee: 2026, mois: m, jour: d) }

    private func depot() throws -> JournalRepository {
        let dossier = FileManager.default.temporaryDirectory.appending(path: "femsante-pourtoi-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: dossier, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: dossier) }
        let base = try BaseDonnees.ouvrirEtMigrer(dossier.appending(path: "t.db").path, Data(repeating: 6, count: 32))
        try base.modifier("INSERT INTO `user` (login) VALUES ('a')")
        var cal = Calendar(identifier: .gregorian); cal.timeZone = TimeZone(identifier: "Europe/Paris")!
        return JournalRepository(base: base, utilisateur: { "1" }, calendrier: cal)
    }

    private struct CatalogueFixe: CatalogueSource {
        let contenu: CatalogueKotlin
        func catalogue() -> CatalogueKotlin { contenu }
    }

    private func catalogue() throws -> CatalogueFixe {
        CatalogueFixe(contenu: try CatalogueTags.decoder(Data(#"""
        [ { "type": "VIDEO", "id": "video_bassin", "zones": ["BASSIN"] },
          { "type": "VIDEO", "id": "video_tete", "zones": ["TETE"] } ]
        """#.utf8)))
    }

    // MARK: - Conversion

    func testLaJourneeEstConvertiePourLeMoteur() {
        let journee = JourneeJournal(
            id: 1, jour: jour(12, 30),
            general: EtatGeneral(estFatiguee: true, douleur: 7),
            psychologique: EtatPsychologique(humeur: .mauvaise, causes: [.stress]),
            symptomes: EtatSymptomes(zones: [.bassin], nausees: true, douleurParZone: [(.bassin, 8), (.tete, 3)]),
            contexte: EtatContexte(activite: .sport))
        let e = EntreeJournal(journee)
        XCTAssertEqual(e.etatGeneral?.niveauDouleur, 7)
        XCTAssertEqual(e.etatSymptomes?.zonesLocalisees.map(\.name), ["BASSIN"])
        XCTAssertEqual(e.etatSymptomes?.nausee, true)
        XCTAssertEqual(e.etatSymptomes?.douleurParZone[.bassin], 8)
        XCTAssertEqual(e.etatSymptomes?.douleurParZone[.tete], 3)
        XCTAssertEqual(e.etatPsychologique?.qualiteJournee.name, "MAUVAISE")
        XCTAssertEqual(e.etatPsychologique?.causesDifficulte.map(\.name), ["STRESS"])
        XCTAssertEqual(e.etatPsychologique?.journeeEmotionnellementDifficile, false)
        XCTAssertEqual(e.etatContexte?.activitePhysique?.name, "SPORT")
    }

    func testUnSousEtatAbsentResteAbsent() {
        let e = EntreeJournal(JourneeJournal(id: 1, jour: jour(12, 30), general: EtatGeneral(douleur: 2)))
        XCTAssertNotNil(e.etatGeneral)
        XCTAssertNil(e.etatSymptomes); XCTAssertNil(e.etatPsychologique); XCTAssertNil(e.etatContexte)
    }

    func testUneZoneRepeteeGardeSaDerniereIntensite() {
        let e = EntreeJournal(JourneeJournal(id: 1, jour: jour(12, 30),
                                             symptomes: EtatSymptomes(douleurParZone: [(.bassin, 3), (.bassin, 9)])))
        XCTAssertEqual(e.etatSymptomes?.douleurParZone[.bassin], 9)
    }

    // MARK: - Lecture du jour

    private struct JournalFixe: EntreesJournalSource {
        var parJour: [JourCalendaire: JourneeJournal]
        var demandes: [JourCalendaire] = []
        func entree(le jour: JourCalendaire) -> JourneeJournal? { parJour[jour] }
        func supprimerEntree(id: Int64) throws {}
    }

    func testOnLitLaSaisieDeAujourdhuiEtPasCelleDHier() async throws {
        let hier = JourneeJournal(id: 1, jour: jour(12, 29), general: EtatGeneral(douleur: 9))
        let repo = SaisieDuJourRepository(journal: JournalFixe(parJour: [jour(12, 29): hier]), aujourdhui: { self.jour(12, 30) })
        let saisie = try await repo.saisieDuJour()
        XCTAssertNil(saisie, "la saisie d'hier ne compte pas pour aujourd'hui")
    }

    func testLeJourSuitLHorloge() async throws {
        var courant = jour(12, 30)
        let a = JourneeJournal(id: 1, jour: jour(12, 30), general: EtatGeneral(douleur: 4))
        let b = JourneeJournal(id: 2, jour: jour(12, 31), general: EtatGeneral(douleur: 8))
        let repo = SaisieDuJourRepository(journal: JournalFixe(parJour: [a.jour: a, b.jour: b]), aujourdhui: { courant })
        let premiere = try await repo.saisieDuJour()
        XCTAssertEqual(premiere?.etatGeneral?.niveauDouleur, 4)
        courant = jour(12, 31)
        let seconde = try await repo.saisieDuJour()
        XCTAssertEqual(seconde?.etatGeneral?.niveauDouleur, 8)
    }

    func testSansBaseOnRetombeSurLeBandeau() async throws {
        let saisie = try await SaisieDuJourRepository(journal: nil).saisieDuJour()
        XCTAssertNil(saisie)
    }

    // MARK: - De bout en bout

    func testUneVraieSaisieEnBaseDonneDesRecommandations() async throws {
        let depot = try depot()
        var b = BrouillonJournee()
        b.definirIntensite(zone: .bassin, niveau: 5) // < 6 : hors mode SOS (qui ne propose que les contenus de crise)
        b.definirMoral(humeur: .mauvaise, causes: [], autres: nil)
        try depot.enregistrer(b, le: jour(12, 30), id: nil)

        let vm = PourToiViewModel(saisie: SaisieDuJourRepository(journal: depot, aujourdhui: { self.jour(12, 30) }), catalogue: try catalogue())
        await vm.rafraichir()
        XCTAssertTrue(vm.etat.aSaisieAujourdhui)
        XCTAssertEqual(vm.etat.gesteDuJour?.id, "video_bassin", "la zone saisie oriente la recommandation")
    }

    func testSansSaisieDuJourEnBaseOnAfficheLeBandeau() async throws {
        let depot = try depot()
        var b = BrouillonJournee(); b.general.douleur = 5
        try depot.enregistrer(b, le: jour(12, 29), id: nil) // hier seulement

        let vm = PourToiViewModel(saisie: SaisieDuJourRepository(journal: depot, aujourdhui: { self.jour(12, 30) }), catalogue: try catalogue())
        await vm.rafraichir()
        XCTAssertFalse(vm.etat.aSaisieAujourdhui)
        XCTAssertTrue(vm.etat.recommandations.isEmpty)
    }
}
