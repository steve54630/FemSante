import XCTest
@testable import FemSante

/// Miroir de `FodmapFilterTest` et `FodmapFoodJsonParserTest` (Android). Le fixture `fodmap_sample.json`
/// est une copie de celui d'Android ; si l'un change, l'autre aussi.
@MainActor
final class FodmapTests: XCTestCase {

    private func echantillon() throws -> [AlimentFodmap] {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "fodmap_sample", withExtension: "json"))
        return try FodmapJSON.decoder(Data(contentsOf: url))
    }

    func testLesEntreesDeCategorieOuStatutInconnusSontIgnorees() throws {
        XCTAssertEqual(try echantillon().count, 3)
    }

    func testLesTroisStatutsSontResolus() throws {
        let aliments = try echantillon()
        XCTAssertEqual(aliments.first { $0.id == "sample_pauvre" }?.statut, .pauvre)
        XCTAssertEqual(aliments.first { $0.id == "sample_modere" }?.statut, .modere)
        XCTAssertEqual(aliments.first { $0.id == "sample_riche" }?.statut, .riche)
    }

    func testPortionEtRemarquesSontConservees() throws {
        let aubergine = try XCTUnwrap(echantillon().first { $0.id == "sample_modere" })
        XCTAssertEqual(aubergine.portion, "75g")
        XCTAssertEqual(aubergine.remarques, "Blanchir réduit les FODMAPs")
        XCTAssertEqual(aubergine.categorie, .legumes)
    }

    func testJSONVideOuIllisibleDonneUnGuideVide() throws {
        XCTAssertEqual(try FodmapJSON.decoder(Data()), [])
        XCTAssertEqual(FodmapJSON.decoderOuVide(nil), [])
        XCTAssertEqual(FodmapJSON.decoderOuVide(Data("pas du json".utf8)), [])
    }

    // MARK: - Filtre

    private let aliments = [
        AlimentFodmap(id: "1", nom: "Carotte", categorie: .legumes, statut: .pauvre, portion: "Libre", remarques: ""),
        AlimentFodmap(id: "2", nom: "Céleri branche", categorie: .legumes, statut: .riche, portion: "0g", remarques: ""),
        AlimentFodmap(id: "3", nom: "Cerise", categorie: .fruits, statut: .riche, portion: "0g", remarques: ""),
    ]

    func testSansFiltreOnObtientTout() {
        XCTAssertEqual(FiltreFodmap.filtrer(aliments, recherche: "", statut: nil).count, 3)
    }

    func testFiltreParStatut() {
        XCTAssertEqual(FiltreFodmap.filtrer(aliments, recherche: "", statut: .riche).count, 2)
    }

    func testRechercheInsensibleALaCasseEtAuxAccents() {
        XCTAssertEqual(FiltreFodmap.filtrer(aliments, recherche: "celeri", statut: nil).count, 1)
        XCTAssertEqual(FiltreFodmap.filtrer(aliments, recherche: "CÉLERI", statut: nil).count, 1)
    }

    func testRechercheEtStatutSeCombinent() {
        // Seule « Cerise » (riche) contient « cer » ; « Céleri branche » (riche aussi) ne correspond pas.
        XCTAssertEqual(FiltreFodmap.filtrer(aliments, recherche: "cer", statut: .riche).map(\.nom), ["Cerise"])
    }

    // MARK: - ViewModel

    private struct SourceFixe: FodmapSource {
        let liste: [AlimentFodmap]
        func tous() -> [AlimentFodmap] { liste }
    }

    func testUnTapDeplieEtReplieLaCarte() {
        let vm = FodmapViewModel(source: SourceFixe(liste: aliments))
        vm.basculer(aliments[0])
        XCTAssertTrue(vm.estDeplie(aliments[0]))
        XCTAssertFalse(vm.estDeplie(aliments[1]))
        vm.basculer(aliments[0])
        XCTAssertFalse(vm.estDeplie(aliments[0]))
    }

    func testLesStatutsSontDansLOrdreDesPuces() {
        XCTAssertEqual(StatutFodmap.allCases.map(\.libelle), ["Pauvre", "Modéré", "Riche"])
    }

    func testLeGuideDeProductionContientDesAlimentsValides() {
        let tous = FodmapRepository().tous() // bundle principal = appli hote des tests
        XCTAssertFalse(tous.isEmpty)
        XCTAssertEqual(Set(tous.map(\.id)).count, tous.count, "identifiants dupliques")
    }
}
