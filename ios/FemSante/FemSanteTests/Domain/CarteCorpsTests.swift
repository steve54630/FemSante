import XCTest
import Shared
@testable import FemSante

/// Geometrie de la carte du corps : les memes zones et le meme toucher qu'Android.
final class CarteCorpsTests: XCTestCase {

    func testLaFaceEtLeDosOntLesZonesDAndroid() {
        XCTAssertEqual(CarteCorps.zones(dos: false).map(\.zone.name), ["TETE", "SEINS", "BRAS", "ABDOMEN", "BASSIN", "CUISSES"])
        XCTAssertEqual(CarteCorps.zones(dos: true).map(\.zone.name), ["HAUT_DOS", "LOMBAIRES", "JAMBES"])
    }

    func testChaqueZoneAUnLibelleFrancais() {
        for z in CarteCorps.zones { XCTAssertNotNil(z.zone.libelle, z.zone.name) }
    }

    func testToucherAuCentreDeChaqueZone() {
        for z in CarteCorps.zones {
            let o = z.formes[0]
            XCTAssertEqual(CarteCorps.zone(enX: o.cx, y: o.cy, dos: z.dos)?.name, z.zone.name, z.zone.name)
        }
    }

    func testToucherHorsDesZonesNeDonneRien() {
        XCTAssertNil(CarteCorps.zone(enX: 5, y: 5, dos: false))
        XCTAssertNil(CarteCorps.zone(enX: 140, y: 400, dos: false), "sous les jambes")
        XCTAssertNil(CarteCorps.zone(enX: 140, y: 143, dos: false), "entre les seins et l'abdomen")
    }

    func testUneZoneDuDosNEstPasTouchableDeFaceEtInversement() {
        // (165, 190) est dans les lombaires (dos) mais dans aucune zone de face : les zones se recouvrent d'un cote a l'autre.
        XCTAssertEqual(CarteCorps.zone(enX: 165, y: 190, dos: true)?.name, "LOMBAIRES")
        XCTAssertNil(CarteCorps.zone(enX: 165, y: 190, dos: false), "les lombaires sont au dos")
        // La tete est de face seulement.
        XCTAssertEqual(CarteCorps.zone(enX: 140, y: 52, dos: false)?.name, "TETE")
        XCTAssertNil(CarteCorps.zone(enX: 140, y: 52, dos: true), "pas de zone de tete au dos")
    }

    func testLesBrasEtLesCuissesOntUneCibleElargie() {
        // Bras : rayon visuel 13 -> la surface tactile va jusqu'a 21 de part et d'autre du centre (x = 90).
        XCTAssertEqual(CarteCorps.zone(enX: 90 - 18, y: 150, dos: false)?.name, "BRAS", "dans la marge tactile")
        XCTAssertNil(CarteCorps.zone(enX: 90 - 23, y: 150, dos: false), "au-dela de la marge")
        // Les jambes (dos) ne sont pas elargies.
        XCTAssertNil(CarteCorps.zone(enX: 124 - 18, y: 330, dos: true))
        XCTAssertEqual(CarteCorps.zone(enX: 124 + 10, y: 330, dos: true)?.name, "JAMBES")
    }

    func testLesDeuxCotesDUneZoneDouble() {
        XCTAssertEqual(CarteCorps.zone(enX: 190, y: 150, dos: false)?.name, "BRAS")
        XCTAssertEqual(CarteCorps.zone(enX: 156, y: 285, dos: false)?.name, "CUISSES")
    }

    func testEchelleDeChaleur() {
        XCTAssertEqual(CarteCorps.chaleur.count, 10)
        XCTAssertEqual(CarteCorps.couleurChaleur(niveau: 1), 0xFCE9C0)
        XCTAssertEqual(CarteCorps.couleurChaleur(niveau: 10), 0xC62D2A)
        XCTAssertEqual(CarteCorps.couleurChaleur(niveau: 0), 0xFCE9C0, "borne basse")
        XCTAssertEqual(CarteCorps.couleurChaleur(niveau: 99), 0xC62D2A, "borne haute")
    }

    func testDescriptionPourVoiceOver() {
        XCTAssertEqual(CarteCorps.descriptionAccessible(zone: .bassin, niveau: 7), "Bassin, douleur niveau 7 sur 10")
        XCTAssertEqual(CarteCorps.descriptionAccessible(zone: .hautDos, niveau: 0), "Haut du dos, aucune douleur")
    }
}
