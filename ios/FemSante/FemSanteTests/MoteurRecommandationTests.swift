import XCTest
import Shared
@testable import FemSante

/// Miroir de `RecommendationEngineTest` (module `:shared`) : memes donnees, memes attentes.
/// Prouve que le moteur Kotlin donne les memes resultats appele depuis Swift.
@MainActor
final class MoteurRecommandationTests: XCTestCase {

    private let moteur = MoteurRecommandation()
    private var catalogue: CatalogueKotlin = [:]

    override func setUpWithError() throws {
        catalogue = try CatalogueTags.decoder(Data(#"""
        [
          { "type": "AUDIO", "id": "audio_sos", "flags": ["SOS"], "zones": ["BASSIN"] },
          { "type": "VIDEO", "id": "video_bassin", "zones": ["BASSIN"] },
          { "type": "PDF", "id": "pdf_mauvaise.pdf", "qualities": ["MAUVAISE"] },
          { "type": "PDF", "id": "pdf_double.pdf", "zones": ["BASSIN"], "qualities": ["MAUVAISE"] },
          { "type": "PDF", "id": "pdf_neutre.pdf" }
        ]
        """#.utf8))
    }

    private func entree(douleur: Int,
                        zones: [PainZone] = [],
                        qualite: DayQuality = .moyenne,
                        douleurParZone: [PainZone: Int] = [:]) -> EntreeJournal {
        EntreeJournal(
            etatGeneral: .init(niveauDouleur: douleur),
            etatSymptomes: .init(zonesLocalisees: zones, douleurParZone: douleurParZone),
            etatPsychologique: .init(qualiteJournee: qualite)
        )
    }

    private func ids(_ recos: [Recommandation]) -> [String] { recos.map(\.id) }

    func testSansSaisieToutLeContenuEstRetourne() {
        let resultat = moteur.recommander(entree: nil, catalogue: catalogue)
        XCTAssertEqual(resultat.count, catalogue.count)
        XCTAssertTrue(resultat.allSatisfy { $0.score == 0 })
    }

    func testModeSOSNeProposeQueLeContenuDeCrise() {
        let resultat = moteur.recommander(entree: entree(douleur: 7, zones: [.bassin]), catalogue: catalogue)
        XCTAssertEqual(ids(resultat), ["audio_sos"])
    }

    func testLeSeuilSOSCommenceADouleur6EtPasA5() {
        let a5 = moteur.recommander(entree: entree(douleur: 5, zones: [.bassin]), catalogue: catalogue)
        let a6 = moteur.recommander(entree: entree(douleur: 6, zones: [.bassin]), catalogue: catalogue)
        XCTAssertGreaterThan(a5.count, 1)
        XCTAssertEqual(ids(a6), ["audio_sos"])
    }

    func testLogiqueOUUnSeulTagCommunSuffitEtLeContenuNeutreEstExclu() {
        let resultat = ids(moteur.recommander(
            entree: entree(douleur: 2, zones: [.bassin], qualite: .mauvaise), catalogue: catalogue))
        XCTAssertTrue(resultat.contains("audio_sos"))
        XCTAssertTrue(resultat.contains("video_bassin"))
        XCTAssertTrue(resultat.contains("pdf_mauvaise.pdf"))
        XCTAssertTrue(resultat.contains("pdf_double.pdf"))
        XCTAssertFalse(resultat.contains("pdf_neutre.pdf"))
    }

    func testLeContenuAvecLePlusDeTagsCommunsRemonteEnPremier() throws {
        let resultat = moteur.recommander(
            entree: entree(douleur: 2, zones: [.bassin], qualite: .mauvaise), catalogue: catalogue)
        let premier = try XCTUnwrap(resultat.first)
        XCTAssertEqual(premier.id, "pdf_double.pdf") // 2 tags communs, premier malgre le type PDF
        XCTAssertEqual(premier.score, 2)
        XCTAssertEqual(premier.type, .pdf)
    }

    func testUneZoneFortePesePlusQu_uneZoneLegere() throws {
        let cat = try CatalogueTags.decoder(Data(#"""
        [ { "type": "VIDEO", "id": "v_bassin", "zones": ["BASSIN"] },
          { "type": "VIDEO", "id": "v_lombaires", "zones": ["LOMBAIRES"] } ]
        """#.utf8))
        let resultat = moteur.recommander(
            entree: entree(douleur: 3, douleurParZone: [.bassin: 8, .lombaires: 2]), catalogue: cat)
        XCTAssertEqual(resultat.first?.id, "v_bassin")
        XCTAssertEqual(resultat.first?.score, 3) // fort => poids 3
        XCTAssertEqual(resultat.first { $0.id == "v_lombaires" }?.score, 1) // leger => poids 1
    }

    func testAPertinenceEgaleLOrdreEstAudioPuisVideoPuisPdf() {
        let resultat = moteur.recommander(
            entree: entree(douleur: 2, zones: [.bassin], qualite: .bonne), catalogue: catalogue)
        let unTag = ids(resultat.filter { $0.score == 1 })
        XCTAssertEqual(unTag, ["audio_sos", "video_bassin", "pdf_double.pdf"])
    }

    func testUnCatalogueVideNeDonneAucuneRecommandation() {
        XCTAssertTrue(moteur.recommander(entree: nil, catalogue: [:]).isEmpty)
        XCTAssertTrue(moteur.recommander(entree: entree(douleur: 9), catalogue: [:]).isEmpty)
    }
}
