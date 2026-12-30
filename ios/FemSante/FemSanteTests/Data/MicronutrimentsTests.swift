import XCTest
@testable import FemSante

/// Miroir de `MicronutrientFilterTest` et `MicronutrientJsonParsingTest` (Android). Les fixtures sont des
/// copies de celles d'Android ; si l'un change, l'autre aussi.
@MainActor
final class MicronutrimentsTests: XCTestCase {

    private func donnees(_ nom: String) throws -> Data {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: nom, withExtension: "json"))
        return try Data(contentsOf: url)
    }

    private func fiches() throws -> [Micronutriment] { try MicronutrimentsJSON.decoderFiches(donnees("micronutrients_sample")) }
    private func interactions() throws -> [InteractionMedicament] {
        try MicronutrimentsJSON.decoderInteractions(donnees("nutrient_interactions_sample"))
    }

    func testLesFichesEtLesInteractionsDuFixtureSeLisent() throws {
        XCTAssertEqual(try fiches().count, 4)
        XCTAssertEqual(try interactions().count, 2)
        for interaction in try interactions() {
            XCTAssertFalse(interaction.medicament.isEmpty)
            XCTAssertFalse(interaction.nutriments.isEmpty)
        }
    }

    func testChaqueFicheALesChampsEssentiels() throws {
        for fiche in try fiches() {
            XCTAssertFalse(fiche.id.isEmpty); XCTAssertFalse(fiche.nom.isEmpty); XCTAssertFalse(fiche.unite.isEmpty)
            XCTAssertFalse(fiche.sources.isEmpty, "aucune source pour \(fiche.id)")
            XCTAssertFalse(fiche.apports.femmes.isEmpty)
            for source in fiche.sources { XCTAssertFalse(source.nom.isEmpty); XCTAssertFalse(source.teneur.isEmpty) }
        }
    }

    func testLesGroupesSontResolusParNom() throws {
        XCTAssertEqual(Set(try fiches().map(\.groupe)), Set(GroupeNutriment.allCases))
    }

    func testLesIdentifiantsSontUniques() throws {
        let ids = try fiches().map(\.id)
        XCTAssertEqual(ids.count, Set(ids).count)
    }

    func testUnGroupeInconnuRefuseLaListe() {
        let json = #"[{"id":"x","name":"X","group":"INCONNU","unit":"mg","intake":{"women":"1","men":"1","pregnant":"1","breastfeeding":"1"}}]"#
        XCTAssertThrowsError(try MicronutrimentsJSON.decoderFiches(Data(json.utf8)))
    }

    func testPremiumAbsentVautPremium() throws {
        let json = #"[{"id":"x","name":"X","group":"MINERAL","unit":"mg","intake":{"women":"1","men":"1","pregnant":"1","breastfeeding":"1"}}]"#
        XCTAssertTrue(try MicronutrimentsJSON.decoderFiches(Data(json.utf8))[0].estPremium)
        XCTAssertFalse(try fiches().first { $0.id == "s-mineral" }!.estPremium) // « premium »: false explicite
    }

    func testLigneMeta() throws {
        let liposoluble = try XCTUnwrap(fiches().first { $0.id == "s-liposoluble" })
        XCTAssertEqual(liposoluble.ligneMeta, "Alias · µg")
        XCTAssertEqual(try XCTUnwrap(fiches().first { $0.id == "s-oligo" }).ligneMeta, "mg")
    }

    func testJSONVideOuIllisibleDonneUneListeVide() throws {
        XCTAssertEqual(try MicronutrimentsJSON.decoderFiches(Data()), [])
        XCTAssertEqual(MicronutrimentsJSON.fichesOuVide(nil), [])
        XCTAssertEqual(MicronutrimentsJSON.interactionsOuVide(Data("pas du json".utf8)), [])
    }

    // MARK: - Filtre

    func testLesGroupesPresentsSontDansLOrdreDeLEnum() throws {
        XCTAssertEqual(FiltreMicronutriments.groupes(de: try fiches()), [.liposoluble, .hydrosoluble, .mineral, .oligo])
    }

    func testFiltreParGroupe() throws {
        let toutes = try fiches()
        for groupe in GroupeNutriment.allCases {
            XCTAssertEqual(FiltreMicronutriments.filtrer(toutes, groupe: groupe).count, 1)
        }
    }

    func testSansGroupeOnObtientToutesLesFiches() throws {
        XCTAssertEqual(FiltreMicronutriments.filtrer(try fiches(), groupe: nil).count, 4)
    }

    // MARK: - ViewModel

    private struct SourceFixe: MicronutrimentsSource {
        let liste: [Micronutriment]
        func fiches() -> [Micronutriment] { liste }
        func interactions() -> [InteractionMedicament] { [] }
    }

    func testLeVerrouPremiumDependDeLAccesCommun() throws {
        let acces = AccesContenuStore(aAcces: false)
        let vm = MicronutrimentsViewModel(source: SourceFixe(liste: try fiches()), acces: acces)
        let payante = try XCTUnwrap(vm.fiches.first { $0.id == "s-liposoluble" })
        let gratuite = try XCTUnwrap(vm.fiches.first { $0.id == "s-mineral" })
        XCTAssertTrue(vm.estVerrouillee(payante))
        XCTAssertFalse(vm.estVerrouillee(gratuite))
        acces.aAcces = true
        XCTAssertFalse(vm.estVerrouillee(payante))
    }

    func testLesDonneesDeProductionSontLisiblesEtLesIdentifiantsUniques() {
        let depot = MicronutrimentsRepository() // bundle principal = appli hote des tests
        XCTAssertFalse(depot.fiches().isEmpty)
        XCTAssertFalse(depot.interactions().isEmpty)
        XCTAssertEqual(Set(depot.fiches().map(\.id)).count, depot.fiches().count)
    }
}
