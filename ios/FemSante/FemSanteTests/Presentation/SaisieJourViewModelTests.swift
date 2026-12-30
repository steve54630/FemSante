import XCTest
import Shared
@testable import FemSante

/// Coque de la saisie : brouillon, enregistrement, refus sans compte. Source factice : aucun acces a l'appli.
@MainActor
final class SaisieJourViewModelTests: XCTestCase {

    private final class SourceFactice: SaisieJournalSource {
        var appels: [(BrouillonJournee, JourCalendaire, Int64?)] = []
        var echec = false
        func enregistrer(_ brouillon: BrouillonJournee, le jour: JourCalendaire, id: Int64?) throws -> Int64 {
            if echec { throw ErreurBase.requete("boom") }
            appels.append((brouillon, jour, id)); return id ?? 1
        }
    }

    private let jour = JourCalendaire(annee: 2026, mois: 12, jour: 3)
    private func vm(_ source: SourceFactice?, compte: Bool = true, existante: JourneeJournal? = nil) -> SaisieJourViewModel {
        SaisieJourViewModel(jour: jour, existante: existante, source: source, peutEnregistrer: compte)
    }

    func testLesQuatreOngletsSontLesMemesQuAndroid() {
        XCTAssertEqual(OngletSaisie.allCases.map(\.titre), ["Corps & douleur", "Moral & sommeil", "Mode de vie", "Mesures"])
        XCTAssertEqual(vm(nil).onglet, .corps)
    }

    func testChangerDOngletConserveLeBrouillon() {
        let v = vm(nil)
        v.brouillon.definirDouleurParZone([(.bassin, 6)])
        v.onglet = .mesures; v.onglet = .moral; v.onglet = .corps
        XCTAssertEqual(v.brouillon.general.douleur, 6)
    }

    func testEnregistrerEcritLeBrouillonEtFermeLEcran() throws {
        let source = SourceFactice(); let v = vm(source)
        v.brouillon.definirMesures(MesuresCorporelles(poidsKg: 60))
        v.enregistrer()
        XCTAssertTrue(v.enregistre); XCTAssertNil(v.erreur)
        let appel = try XCTUnwrap(source.appels.first)
        XCTAssertEqual(appel.0.mesures.poidsKg, 60); XCTAssertEqual(appel.1, jour); XCTAssertNil(appel.2, "creation")
    }

    func testModifierEnvoieLIdentifiantEtPrerempliLaSaisie() throws {
        let source = SourceFactice()
        let existante = JourneeJournal(id: 7, jour: jour, general: EtatGeneral(estFatiguee: true, douleur: 4))
        let v = vm(source, existante: existante)
        XCTAssertTrue(v.estModification); XCTAssertTrue(v.brouillon.general.estFatiguee)
        v.enregistrer()
        XCTAssertEqual(source.appels.first?.2, 7)
    }

    func testSansCompteRienNEstEcrit() {
        let source = SourceFactice(); let v = vm(source, compte: false)
        v.enregistrer()
        XCTAssertFalse(v.enregistre); XCTAssertEqual(v.erreur, "Erreur d'authentification"); XCTAssertTrue(source.appels.isEmpty)
    }

    func testUneErreurDEcritureResteSurLEcranAvecUnMessage() {
        let source = SourceFactice(); source.echec = true
        let v = vm(source)
        v.enregistrer()
        XCTAssertFalse(v.enregistre); XCTAssertEqual(v.erreur, "Une erreur est survenue, réessaie dans un instant.")
        source.echec = false
        v.enregistrer()
        XCTAssertTrue(v.enregistre); XCTAssertNil(v.erreur, "on peut reessayer")
    }

    func testLeRetourDemandeToujoursConfirmation() {
        let v = vm(nil)
        v.demanderAbandon()
        XCTAssertTrue(v.abandonDemande)
    }

    func testLeTitreEstLeJourEnToutesLettres() {
        XCTAssertEqual(vm(nil).titre, jour.titreLong)
    }
}
