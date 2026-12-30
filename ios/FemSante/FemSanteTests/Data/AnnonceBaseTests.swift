import XCTest
@testable import FemSante

/// L'annonce « base reinitialisee » : montree une fois, meme apres un redemarrage. Chaque test a sa propre suite de
/// preferences, supprimee a la fin : ni les preferences ni la base reelles ne sont touchees.
final class AnnonceBaseTests: XCTestCase {

    private func suite() -> UserDefaults {
        let nom = "fr.femsante.tests.annonce.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: nom)!
        addTeardownBlock { defaults.removePersistentDomain(forName: nom) }
        return defaults
    }

    func testRienAAnnoncerParDefaut() {
        XCTAssertFalse(AnnonceBaseReinitialisee(preferences: suite()).enAttente)
    }

    func testSignalerPuisMarquerVue() {
        let a = AnnonceBaseReinitialisee(preferences: suite())
        a.signaler()
        XCTAssertTrue(a.enAttente)
        a.marquerVue()
        XCTAssertFalse(a.enAttente)
    }

    func testL_annonceSurvitAuRedemarrageTantQuElleNEstPasVue() {
        let prefs = suite()
        AnnonceBaseReinitialisee(preferences: prefs).signaler()
        XCTAssertTrue(AnnonceBaseReinitialisee(preferences: prefs).enAttente, "appli fermee avant lecture : on la remontre")
        AnnonceBaseReinitialisee(preferences: prefs).marquerVue()
        XCTAssertFalse(AnnonceBaseReinitialisee(preferences: prefs).enAttente, "vue une fois, plus jamais")
    }

    func testSignalerDeuxFoisNeCreePasDeSecondeAnnonce() {
        let a = AnnonceBaseReinitialisee(preferences: suite())
        a.signaler(); a.signaler()
        a.marquerVue()
        XCTAssertFalse(a.enAttente)
    }

    func testMarquerVueSansAnnonceNeFaitRien() {
        let a = AnnonceBaseReinitialisee(preferences: suite())
        a.marquerVue()
        XCTAssertFalse(a.enAttente)
    }

    func testSousTestLesPreferencesParDefautSontIsolees() {
        XCTAssertNotEqual(EnvironnementApp.preferences, UserDefaults.standard)
        let a = AnnonceBaseReinitialisee()
        a.signaler()
        XCTAssertFalse(UserDefaults.standard.bool(forKey: "annonce_base_reinitialisee_en_attente"), "la vraie preference n'est pas touchee")
        a.marquerVue()
    }

    func testLesTextesNeFontPasPeurNiNeCulpabilisent() {
        let tout = [BaseReinitialiseeView.titre, BaseReinitialiseeView.explication, BaseReinitialiseeView.rassurance].joined(separator: " ")
        XCTAssertTrue(tout.contains("Ce n'est pas de ta faute"))
        XCTAssertTrue(tout.contains("jamais envoyées"))
        for mot in ["perdu", "erreur", "échec", "problème"] { XCTAssertFalse(tout.lowercased().contains(mot), mot) }
    }
}
