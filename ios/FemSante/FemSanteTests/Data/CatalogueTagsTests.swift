import XCTest
import Shared
@testable import FemSante

/// Miroir de `ContentTagJsonParserTest` (Android) : meme fixture, memes attentes.
/// Le fixture `content_tags_sample.json` est une copie de celui d'Android ; si l'un change, l'autre aussi.
@MainActor
final class CatalogueTagsTests: XCTestCase {

    private var catalogue: CatalogueKotlin = [:]

    override func setUpWithError() throws {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "content_tags_sample", withExtension: "json"))
        catalogue = try CatalogueTags.decoder(Data(contentsOf: url))
    }

    private func tags(_ type: ContentType, _ id: String) throws -> Set<AnyHashable> {
        try XCTUnwrap(catalogue[ContentRef(type: type, id: id)])
    }

    private func json(_ texte: String) -> Data { Data(texte.utf8) }

    // MARK: - Fixture partage avec Android

    func testToutesLesEntreesDuFixtureSontDecodees() {
        XCTAssertEqual(catalogue.count, 4)
    }

    func testLesTypesDeContenuSontResolus() {
        XCTAssertNotNil(catalogue[ContentRef(type: .pdf, id: "sample_pdf")])
        XCTAssertNotNil(catalogue[ContentRef(type: .video, id: "sample_video")])
        XCTAssertNotNil(catalogue[ContentRef(type: .audio, id: "sample_audio")])
        XCTAssertNotNil(catalogue[ContentRef(type: .toolbox, id: "sample_toolbox")])
    }

    func testZonesEtDrapeauxDeLaFicheOutil() throws {
        let attendu: Set<AnyHashable> = [JournalTagZone(zone: .bassin), JournalTagSos.shared]
        XCTAssertEqual(try tags(.toolbox, "sample_toolbox"), attendu)
    }

    func testZonesEtDrapeauxDuPdf() throws {
        let attendu: Set<AnyHashable> = [JournalTagZone(zone: .abdomen), JournalTagDigestif.shared]
        XCTAssertEqual(try tags(.pdf, "sample_pdf"), attendu)
    }

    func testCausesQualitesActivitesEtDrapeauxDeLaVideo() throws {
        let attendu: Set<AnyHashable> = [
            JournalTagCause(cause: .stress),
            JournalTagQuality(quality: .moyenne),
            JournalTagActivity(activity: .repos),
            JournalTagEmotionallementDifficile.shared,
            JournalTagSos.shared,
        ]
        XCTAssertEqual(try tags(.video, "sample_video"), attendu)
    }

    func testUneEntreeSansTagsDonneUnEnsembleVide() throws {
        XCTAssertTrue(try tags(.audio, "sample_audio").isEmpty)
    }

    // MARK: - Comportements a garder identiques a Android

    func testUneZoneInconnueEstUneErreur() {
        let data = json(#"[{"type":"PDF","id":"a","zones":["GENOU"]}]"#)
        XCTAssertThrowsError(try CatalogueTags.decoder(data)) {
            XCTAssertEqual($0 as? ErreurCatalogue, .valeurInconnue(champ: "zones", valeur: "GENOU"))
        }
    }

    func testUnTypeInconnuEstUneErreur() {
        let data = json(#"[{"type":"LIVRE","id":"a"}]"#)
        XCTAssertThrowsError(try CatalogueTags.decoder(data)) {
            XCTAssertEqual($0 as? ErreurCatalogue, .valeurInconnue(champ: "type", valeur: "LIVRE"))
        }
    }

    func testUnDrapeauInconnuEstIgnore() throws {
        let c = try CatalogueTags.decoder(json(#"[{"type":"PDF","id":"a","flags":["NOUVEAU","SOS"]}]"#))
        XCTAssertEqual(c[ContentRef(type: .pdf, id: "a")], [JournalTagSos.shared])
    }

    func testUneZoneAvecUnSouligneEstTrouvee() throws {
        let c = try CatalogueTags.decoder(json(#"[{"type":"PDF","id":"a","zones":["HAUT_DOS"]}]"#))
        XCTAssertEqual(c[ContentRef(type: .pdf, id: "a")], [JournalTagZone(zone: .hautDos)])
    }

    func testLaDerniereLigneDunContenuDupliqueL_emporte() throws {
        let data = json(#"[{"type":"PDF","id":"a","flags":["SOS"]},{"type":"PDF","id":"a","flags":["DIGESTIF"]}]"#)
        let c = try CatalogueTags.decoder(data)
        XCTAssertEqual(c.count, 1)
        XCTAssertEqual(c[ContentRef(type: .pdf, id: "a")], [JournalTagDigestif.shared])
    }

    // MARK: - Repli sans donnees

    func testUnJsonVideDonneUnCatalogueVide() throws {
        XCTAssertTrue(try CatalogueTags.decoder(json("  \n")).isEmpty)
        XCTAssertTrue(try CatalogueTags.decoder(json("[]")).isEmpty)
    }

    func testUnJsonIllisibleEstUneErreur() {
        XCTAssertThrowsError(try CatalogueTags.decoder(json("pas du json"))) {
            XCTAssertEqual($0 as? ErreurCatalogue, .jsonIllisible)
        }
    }

    func testDecoderOuVideNePlantePasEtRendUnCatalogueVide() {
        XCTAssertTrue(CatalogueTags.decoderOuVide(nil).isEmpty)
        XCTAssertTrue(CatalogueTags.decoderOuVide(json("pas du json")).isEmpty)
        XCTAssertTrue(CatalogueTags.decoderOuVide(json(#"[{"type":"PDF","id":"a","zones":["GENOU"]}]"#)).isEmpty)
    }
}
