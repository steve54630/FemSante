import XCTest
@testable import FemSante

/// Garde-fou : un test qui utilise un point d'acces PAR DEFAUT ne touche jamais l'etat reel de l'appli.
@MainActor
final class IsolationTests: XCTestCase {

    private let vraiServiceBase = "fr.femsante.app.base"
    private let vraiServiceReglages = "fr.femsante.app.reglages-cycle"
    private let vraiServiceSession = "fr.femsante.app.session"

    func testSousTestLesServicesParDefautSontIsoles() {
        XCTAssertTrue(EnvironnementApp.sousTest)
        XCTAssertNotEqual(TrousseauCleBase().service, vraiServiceBase)
        XCTAssertNotEqual(TrousseauReglagesCycle().service, vraiServiceReglages)
        XCTAssertNotEqual(TrousseauSession().service, vraiServiceSession)
        XCTAssertTrue(TrousseauCleBase().service.hasSuffix(".tests"))
    }

    func testLeDossierEtLesPreferencesParDefautSontIsoles() throws {
        let dossier = try BaseDonnees.dossier()
        XCTAssertEqual(dossier.lastPathComponent, "FemSante.tests", "pas le dossier reel « FemSante »")
        XCTAssertNotEqual(EnvironnementApp.preferences, UserDefaults.standard)
        addTeardownBlock { try? FileManager.default.removeItem(at: dossier) }
    }

    /// Le test qui aurait efface la vraie cle : on constate que la vraie cle n'a pas bougé.
    func testEffacerParDefautNeToucheNiLaVraieCleNiLaVraieSession() throws {
        let vraieCle = TrousseauCleBase(service: vraiServiceBase)   // lecture seule ci-dessous
        let avant = vraieCle.lire()

        let parDefaut = TrousseauCleBase()
        _ = try parDefaut.obtenir()
        addTeardownBlock { parDefaut.effacer() }
        parDefaut.effacer()
        TrousseauReglagesCycle().effacer()
        TrousseauSession().effacer()
        BaseDonnees.effacerTout(dossier: FileManager.default.temporaryDirectory.appending(path: "inexistant-\(UUID().uuidString)"))

        XCTAssertEqual(vraieCle.lire(), avant, "la vraie cle de chiffrement est intacte")
    }
}
