import XCTest
import Shared
@testable import FemSante

final class FormatsSaisieTests: XCTestCase {

    func testLaVirguleEtLePointSontAcceptes() {
        XCTAssertEqual(FormatsSaisie.decimal("60,5"), 60.5)
        XCTAssertEqual(FormatsSaisie.decimal("60.5"), 60.5)
        XCTAssertEqual(FormatsSaisie.decimal(" 72 "), 72)
        XCTAssertEqual(FormatsSaisie.decimal("0,"), 0)
    }

    func testVideOuIllisibleDonneAucuneValeur() {
        XCTAssertNil(FormatsSaisie.decimal(""))
        XCTAssertNil(FormatsSaisie.decimal("   "))
        XCTAssertNil(FormatsSaisie.decimal("abc"))
        XCTAssertNil(FormatsSaisie.decimal("6a"))
        XCTAssertNil(FormatsSaisie.decimal(","))
    }

    func testAffichageDUnNombre() {
        XCTAssertEqual(FormatsSaisie.texteDecimal(60), "60")
        XCTAssertEqual(FormatsSaisie.texteDecimal(60.5), "60.5")
        XCTAssertEqual(FormatsSaisie.texteDecimal(nil), "")
        XCTAssertEqual(FormatsSaisie.texteDecimal(0), "0")
    }

    func testHeures() {
        XCTAssertEqual(FormatsSaisie.heure(0), "00:00")
        XCTAssertEqual(FormatsSaisie.heure(23 * 60), "23:00")
        XCTAssertEqual(FormatsSaisie.heure(7 * 60 + 5), "07:05")
    }

    func testDureeDeSommeil() {
        XCTAssertEqual(FormatsSaisie.duree(coucher: 23 * 60, lever: 7 * 60), "8 h 00", "passage de minuit")
        XCTAssertEqual(FormatsSaisie.duree(coucher: 22 * 60 + 30, lever: 6 * 60 + 45), "8 h 15")
        XCTAssertEqual(FormatsSaisie.duree(coucher: 1 * 60, lever: 9 * 60), "8 h 00", "apres minuit")
        XCTAssertEqual(FormatsSaisie.duree(coucher: 420, lever: 420), "24 h 00", "meme heure : 24 h, comme Android")
    }

    func testLesLibellesDesPucesSontEnFrancais() {
        XCTAssertEqual(DayQuality.entries.map(\.libelleSaisie), ["Bonne", "Moyenne", "Mauvaise"])
        XCTAssertEqual(DifficultyCause.entries.map(\.libelleSaisie), ["Colère", "Stress", "Tristesse", "Autre"])
        XCTAssertEqual(PhysicalActivity.entries.map(\.libelleSaisie), ["Repos", "Marche", "Sport"])
    }
}
