import XCTest
@testable import FemSante

/// Parite avec `bottom_nav_alim.xml` et `strings.xml` : memes onglets, meme ordre, memes libelles.
@MainActor
final class NutritionTests: XCTestCase {
    func testLesOngletsNutritionSontDansLOrdreDAndroid() {
        XCTAssertEqual(OngletNutrition.allCases.map(\.titre), ["Recettes", "Ma liste", "Ressources nutrition"])
    }
}
