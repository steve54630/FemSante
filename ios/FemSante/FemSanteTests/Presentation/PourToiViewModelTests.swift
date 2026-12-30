import XCTest
import Shared
@testable import FemSante

/// Miroir de `PourToiViewModelTest` (Android) pour la partie recommandations.
@MainActor
final class PourToiViewModelTests: XCTestCase {

    private struct SaisieFixe: SaisieDuJourSource {
        let entree: EntreeJournal?
        func saisieDuJour() async throws -> EntreeJournal? { entree }
    }
    private struct SaisieEnEchec: SaisieDuJourSource {
        struct Panne: Error {}
        func saisieDuJour() async throws -> EntreeJournal? { throw Panne() }
    }
    private struct CatalogueFixe: CatalogueSource {
        let contenu: CatalogueKotlin
        func catalogue() -> CatalogueKotlin { contenu }
    }

    private func catalogue() throws -> CatalogueFixe {
        CatalogueFixe(contenu: try CatalogueTags.decoder(Data(#"""
        [ { "type": "AUDIO", "id": "audio_sos", "flags": ["SOS"], "zones": ["BASSIN"] },
          { "type": "VIDEO", "id": "video_bassin", "zones": ["BASSIN"] },
          { "type": "PDF", "id": "la_bouillotte.pdf", "zones": ["BASSIN"], "qualities": ["MAUVAISE"] } ]
        """#.utf8)))
    }

    private func entreeBassin(douleur: Int = 2) -> EntreeJournal {
        EntreeJournal(etatGeneral: .init(niveauDouleur: douleur),
                      etatSymptomes: .init(zonesLocalisees: [.bassin]),
                      etatPsychologique: .init(qualiteJournee: .mauvaise))
    }

    func testAuDemarrageOnEstEnChargement() throws {
        let vm = PourToiViewModel(saisie: SaisieFixe(entree: nil), catalogue: try catalogue())
        XCTAssertTrue(vm.etat.chargement)
    }

    func testSansSaisieAucuneRecommandationEtLeBandeauEstAffiche() async throws {
        let vm = PourToiViewModel(saisie: SaisieFixe(entree: nil), catalogue: try catalogue())
        await vm.rafraichir()
        XCTAssertFalse(vm.etat.chargement)
        XCTAssertFalse(vm.etat.aSaisieAujourdhui)
        XCTAssertTrue(vm.etat.recommandations.isEmpty)
        XCTAssertNil(vm.etat.gesteDuJour)
    }

    func testAvecSaisieLeGesteDuJourEstLaMeilleureRecommandation() async throws {
        let vm = PourToiViewModel(saisie: SaisieFixe(entree: entreeBassin()), catalogue: try catalogue())
        await vm.rafraichir()
        XCTAssertTrue(vm.etat.aSaisieAujourdhui)
        XCTAssertEqual(vm.etat.gesteDuJour?.id, "la_bouillotte.pdf") // 2 tags communs
        XCTAssertEqual(vm.etat.autresRecommandations.map(\.id), ["audio_sos", "video_bassin"])
    }

    func testEnModeSOSSeulLeContenuDeCriseEstPropose() async throws {
        let vm = PourToiViewModel(saisie: SaisieFixe(entree: entreeBassin(douleur: 8)), catalogue: try catalogue())
        await vm.rafraichir()
        XCTAssertEqual(vm.etat.recommandations.map(\.id), ["audio_sos"])
        XCTAssertTrue(vm.etat.autresRecommandations.isEmpty)
    }

    func testUneSaisieIllisibleSeRepliSilencieusementSurAucuneSaisie() async throws {
        let vm = PourToiViewModel(saisie: SaisieEnEchec(), catalogue: try catalogue())
        await vm.rafraichir()
        XCTAssertFalse(vm.etat.chargement)
        XCTAssertFalse(vm.etat.aSaisieAujourdhui)
        XCTAssertTrue(vm.etat.recommandations.isEmpty)
    }

    func testUnCatalogueVideDonneUnEtatVideSansPlantage() async {
        let vm = PourToiViewModel(saisie: SaisieFixe(entree: entreeBassin()), catalogue: CatalogueFixe(contenu: [:]))
        await vm.rafraichir()
        XCTAssertTrue(vm.etat.aSaisieAujourdhui)
        XCTAssertTrue(vm.etat.recommandations.isEmpty)
    }

    func testLesAutresRecommandationsSontLimiteesACinq() {
        let etat = PourToiEtat(
            recommandations: (0..<9).map { Recommandation(type: .pdf, id: "c\($0)", score: 9 - $0) },
            aSaisieAujourdhui: true, chargement: false)
        XCTAssertEqual(etat.autresRecommandations.map(\.id), ["c1", "c2", "c3", "c4", "c5"])
    }

    func testLeTitreEstHumaniseCommeSurAndroid() {
        XCTAssertEqual(Recommandation(type: .pdf, id: "automassage_ventre.pdf", score: 1).titre, "Automassage ventre")
        XCTAssertEqual(Recommandation(type: .audio, id: "respiration", score: 1).titre, "Respiration")
        XCTAssertEqual(Recommandation(type: .toolbox, id: "", score: 1).titre, "")
    }
}
