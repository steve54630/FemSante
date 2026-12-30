import XCTest
@testable import FemSante

/// Miroir de la logique de `PremiumUpsellActivity` et `SubscriptionOffers` (Android).
@MainActor
final class PremiumTests: XCTestCase {

    func testLesOffresSontCellesDAndroidDansLOrdreDAffichage() {
        XCTAssertEqual(OffresAbonnement.affichees.map(\.cle),
                       ["free;0.00", "30;9.90", "90;19.90", "365;69.90", "A vie;250.00"])
    }

    func testUneSeuleOffreEstRecommandeeEtCEstLaPlusLongue() {
        let recommandees = OffresAbonnement.affichees.filter(\.recommandee)
        XCTAssertEqual(recommandees, [OffresAbonnement.douzeMois])
        XCTAssertEqual(OffresAbonnement.parDefaut, OffresAbonnement.douzeMois)
    }

    func testLesClesSontUniques() {
        let cles = OffresAbonnement.affichees.map(\.cle)
        XCTAssertEqual(cles.count, Set(cles).count)
    }

    func testLEssaiGratuitEstLaSeuleOffreReconnueCommeEssai() {
        XCTAssertEqual(OffresAbonnement.affichees.filter(\.estEssaiGratuit), [OffresAbonnement.essaiGratuit])
    }

    func testLaRecommandeeEstPreselectionneeEtLeBoutonMeneAuPaiement() {
        let vm = PremiumViewModel()
        XCTAssertTrue(vm.estChoisie(OffresAbonnement.douzeMois))
        XCTAssertFalse(vm.estChoisie(OffresAbonnement.unMois))
        XCTAssertEqual(vm.libelleBouton, "Continuer vers le paiement")
    }

    func testChoisirLEssaiChangeLeLibelleDuBouton() {
        let vm = PremiumViewModel()
        vm.choisir(OffresAbonnement.essaiGratuit)
        XCTAssertEqual(vm.libelleBouton, "Activer l'essai gratuit")
        XCTAssertFalse(vm.estChoisie(OffresAbonnement.douzeMois))
        vm.choisir(OffresAbonnement.aVie)
        XCTAssertEqual(vm.libelleBouton, "Continuer vers le paiement")
    }

    func testValiderTransmetLOffreChoisie() {
        var recue: OffreAbonnement?
        let vm = PremiumViewModel { recue = $0 }
        vm.choisir(OffresAbonnement.troisMois)
        vm.valider()
        XCTAssertEqual(recue, OffresAbonnement.troisMois)
    }
}
