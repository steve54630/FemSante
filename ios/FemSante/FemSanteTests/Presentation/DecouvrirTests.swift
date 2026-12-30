import XCTest
@testable import FemSante

/// Verifie la parite avec Android (`fragment_explore.xml`, `strings.xml`) : memes libelles, meme ordre.
@MainActor
final class DecouvrirTests: XCTestCase {

    func testLesRubriquesSontDansLOrdreEtAvecLesLibellesDAndroid() {
        XCTAssertEqual(RubriqueDecouvrir.allCases.map(\.titre),
                       ["Nutrition", "Bien dans ta tête", "Bien dans ton corps", "Boîte à outils"])
    }

    func testLesOngletsSontDansLOrdreDAndroid() {
        XCTAssertEqual(Onglet.allCases.map(\.titre), ["Pour toi", "Découvrir", "Calendrier", "Mon compte"])
    }
}
