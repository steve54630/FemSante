import XCTest
@testable import FemSante

/// Miroir de `ResourceDocumentJsonParserTest` (Android). Le fixture `resources_sample.json` est une
/// copie de celui d'Android ; si l'un change, l'autre aussi.
@MainActor
final class RessourcesTests: XCTestCase {

    private func documents() throws -> [DocumentRessource] {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "resources_sample", withExtension: "json"))
        return try RessourcesJSON.decoder(Data(contentsOf: url))
    }

    func testLesEntreesSansTitreSontIgnorees() throws {
        XCTAssertEqual(try documents().count, 2)
    }

    func testLIdSeDeduitDuPdfQuandIlEstAbsent() throws {
        let b = try XCTUnwrap(documents().first { $0.pdf == "sample_b.pdf" })
        XCTAssertEqual(b.id, "sample_b")
        XCTAssertEqual(b.titre, "Fiche B sans id")
    }

    func testLesChampsCompletsSontConserves() throws {
        let a = try XCTUnwrap(documents().first { $0.id == "sample_a" })
        XCTAssertEqual(a.pdf, "sample_a.pdf")
        XCTAssertEqual(a.titre, "Fiche A")
    }

    func testJSONVideOuIllisibleDonneAucuneFiche() throws {
        XCTAssertEqual(try RessourcesJSON.decoder(Data()), [])
        XCTAssertEqual(RessourcesJSON.decoderOuVide(nil), [])
        XCTAssertEqual(RessourcesJSON.decoderOuVide(Data("pas du json".utf8)), [])
    }

    private struct SourceFixe: RessourcesSource {
        let liste: [DocumentRessource]
        func documents() -> [DocumentRessource] { liste }
        func urlPdf(de document: DocumentRessource) -> URL? { nil }
    }

    func testLesLignesSuiventLOrdreDAndroid() {
        let doc = DocumentRessource(id: "gluten", pdf: "gluten.pdf", titre: "Sensibilité au gluten")
        let vm = RessourcesViewModel(source: SourceFixe(liste: [doc]))
        XCTAssertEqual(vm.lignes.map(\.titre),
                       ["Sensibilité au gluten", "Les secrets des micronutriments", "Guide FODMAP"])
    }

    func testLesVraiesFichesPdfSontDansLAppli() {
        let repo = RessourcesRepository() // bundle principal = appli hote des tests
        // Chaque fiche du catalogue de production doit avoir son fichier PDF.
        for document in repo.documents() {
            XCTAssertNotNil(repo.urlPdf(de: document), "PDF manquant : \(document.pdf)")
        }
    }
}
