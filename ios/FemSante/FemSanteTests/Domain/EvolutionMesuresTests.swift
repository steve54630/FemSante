import XCTest
@testable import FemSante

/// « Mon evolution » : series, resume et formats de `MeasureTrendActivity` (Android). Valeurs pures.
final class EvolutionMesuresTests: XCTestCase {

    private func j(_ m: Int, _ d: Int) -> JourCalendaire { JourCalendaire(annee: 2026, mois: m, jour: d) }
    private func h(_ m: Int, _ d: Int, poids: Double? = nil, taille: Double? = nil) -> MesuresDuJour {
        MesuresDuJour(jour: j(m, d), mesures: MesuresCorporelles(poidsKg: poids, tailleCm: taille))
    }

    func testLesSixMesuresDansLOrdreDesPuces() {
        XCTAssertEqual(MetriqueMesure.allCases.map(\.libelle), ["Poids", "Taille", "Hanches", "Cuisses", "Poitrine", "Bras"])
        XCTAssertEqual(MetriqueMesure.allCases.map(\.unite), ["kg", "cm", "cm", "cm", "cm", "cm"])
    }

    func testLaSerieIgnoreLesJoursSansCetteMesure() {
        let histo = [h(10, 2, poids: 63), h(10, 9, taille: 74), h(10, 16, poids: 62)]
        XCTAssertEqual(EvolutionMesures.serie(.poids, dans: histo).map(\.valeur), [63, 62])
        XCTAssertEqual(EvolutionMesures.serie(.taille, dans: histo).map(\.valeur), [74])
        XCTAssertTrue(EvolutionMesures.serie(.bras, dans: histo).isEmpty)
    }

    func testLaSerieEstDuPlusAncienAuPlusRecent() {
        let histo = [h(11, 5, poids: 61), h(10, 2, poids: 63)]
        XCTAssertEqual(EvolutionMesures.serie(.poids, dans: histo).map(\.valeur), [63, 61])
    }

    func testResumeSansMesure() {
        XCTAssertEqual(EvolutionMesures.resume(.poids, serie: []), "Aucune mesure enregistrée pour l'instant.")
    }

    func testResumeAvecUneSeuleMesure() {
        let s = EvolutionMesures.serie(.poids, dans: [h(10, 2, poids: 62)])
        XCTAssertEqual(EvolutionMesures.resume(.poids, serie: s), "Poids : 62 kg (1 mesure)")
    }

    func testResumeAvecBaisseHausseEtStabilite() {
        func resume(_ a: Double, _ b: Double) -> String {
            EvolutionMesures.resume(.poids, serie: EvolutionMesures.serie(.poids, dans: [h(10, 2, poids: a), h(11, 2, poids: b)]))
        }
        XCTAssertEqual(resume(62, 60.5), "Poids : 62 → 60,5 kg (-1,5 kg)")
        XCTAssertEqual(resume(60, 62), "Poids : 60 → 62 kg (+2 kg)")
        XCTAssertEqual(resume(60, 60), "Poids : 60 → 60 kg (stable)")
    }

    func testResumeEnCentimetres() {
        let s = EvolutionMesures.serie(.taille, dans: [h(10, 2, taille: 74), h(12, 3, taille: 71)])
        XCTAssertEqual(EvolutionMesures.resume(.taille, serie: s), "Taille : 74 → 71 cm (-3 cm)")
    }

    func testNombresEntiersSansDecimaleSinonUneDecimaleAvecVirgule() {
        XCTAssertEqual(EvolutionMesures.nombre(60), "60")
        XCTAssertEqual(EvolutionMesures.nombre(60.5), "60,5")
        XCTAssertEqual(EvolutionMesures.nombre(60.04), "60,0", "une decimale, comme `%.1f`")
        XCTAssertEqual(EvolutionMesures.nombre(0), "0")
    }

    func testEtiquetteDeDate() {
        XCTAssertEqual(PointMesure(jour: j(12, 3), valeur: 1).etiquette, "03/12")
        XCTAssertEqual(PointMesure(jour: j(1, 25), valeur: 1).etiquette, "25/01")
    }
}
