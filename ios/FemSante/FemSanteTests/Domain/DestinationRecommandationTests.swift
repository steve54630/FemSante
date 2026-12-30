import XCTest
@testable import FemSante

/// Ou mene chaque type de recommandation (`RecommendationLauncher`, Android). Valeurs pures, sans l'appli.
final class DestinationRecommandationTests: XCTestCase {

    private let medias = [
        ContenuMedia(titre: "SOS Douleurs", type: .video, categorie: .yoga, module: .corps, estPremium: false, aPdf: false),
        ContenuMedia(titre: "Base vivantielle", type: .audio, categorie: .hypnose, module: .tete, estPremium: true, aPdf: false)
    ]
    private let fiches = [
        FicheNaturo(id: "bouillotte", titre: "Bouillotte", categorie: .thermotherapie, auteur: AuteurNaturo(nom: "A", role: "B"),
                    resume: "", elements: [], protocoles: [], precautions: [])
    ]

    private func destination(_ type: TypeContenu, _ id: String) -> DestinationRecommandation? {
        DestinationRecommandation.pour(Recommandation(type: type, id: id, score: 1), medias: medias, fiches: fiches)
    }

    func testUnPdfAvecExtensionOuvreLaFichePdf() {
        XCTAssertEqual(destination(.pdf, "gluten.pdf"), .pdf(nomFichier: "gluten.pdf"))
    }

    func testUnPdfSansExtensionVisePlusieursRecettesDoncOuvreNutrition() {
        XCTAssertEqual(destination(.pdf, "breakfast"), .nutrition)
        XCTAssertEqual(destination(.pdf, "entries"), .nutrition)
    }

    func testUneVideoEtUnAudioSontRetrouvesParLeurTitre() {
        XCTAssertEqual(destination(.video, "SOS Douleurs"), .media(medias[0]))
        XCTAssertEqual(destination(.audio, "Base vivantielle"), .media(medias[1]))
    }

    func testUnTitreDeVideoNeSertPasPourUnAudio() {
        XCTAssertNil(destination(.audio, "SOS Douleurs"))
        XCTAssertNil(destination(.video, "Base vivantielle"))
    }

    func testUneFicheDeLaBoiteAOutilsEstRetrouveeParSonId() {
        XCTAssertEqual(destination(.toolbox, "bouillotte"), .fiche(fiches[0]))
    }

    func testUnContenuInconnuNeDonneRien() {
        XCTAssertNil(destination(.video, "N'existe pas"))
        XCTAssertNil(destination(.audio, "N'existe pas"))
        XCTAssertNil(destination(.toolbox, "n_existe_pas"))
    }

    func testLaCasseCompte() {
        XCTAssertNil(destination(.video, "sos douleurs"))
    }
}
