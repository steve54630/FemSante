import XCTest
import Shared
@testable import FemSante

/// Regles de coherence de la saisie (`EntryViewModel`, Android). Aucun acces a l'appli : valeurs pures.
final class BrouillonJourneeTests: XCTestCase {

    func testUneNouvelleJourneeCommenceComme_Android() {
        let b = BrouillonJournee()
        XCTAssertEqual(b.psychologique.humeur.name, "MOYENNE")
        XCTAssertEqual(b.contexte.activite?.name, "REPOS")
        XCTAssertEqual(b.general.douleur, 0)
        XCTAssertTrue(b.symptomes.douleurParZone.isEmpty)
        XCTAssertEqual(b.symptomes.bristol, .nonRenseigne)
    }

    func testLaDouleurDuJourEstLIntensiteMaximaleDesZones() {
        var b = BrouillonJournee()
        b.definirDouleurParZone([(.tete, 3), (.bassin, 8), (.lombaires, 5)])
        XCTAssertEqual(b.general.douleur, 8)
        XCTAssertEqual(b.symptomes.zones.map(\.name), ["TETE", "BASSIN", "LOMBAIRES"], "la liste des zones suit les zones douloureuses, dans l'ordre")
        b.definirDouleurParZone([(.tete, 2)])
        XCTAssertEqual(b.general.douleur, 2)
        XCTAssertEqual(b.symptomes.zones.map(\.name), ["TETE"])
        b.definirDouleurParZone([])
        XCTAssertEqual(b.general.douleur, 0, "plus aucune zone : douleur du jour a 0")
        XCTAssertTrue(b.symptomes.zones.isEmpty)
    }

    func testLaDouleurNeToucheNiLaFatigueNiLeSommeil() {
        var b = BrouillonJournee()
        b.definirFatigue(true); b.definirSommeil(coucherMinutes: 1380, leverMinutes: 420)
        b.definirDouleurParZone([(.bassin, 9)])
        XCTAssertTrue(b.general.estFatiguee)
        XCTAssertEqual(b.general.coucherMinutes, 1380); XCTAssertEqual(b.general.leverMinutes, 420)
    }

    func testConstipationEtDiarrheeSExcluent() {
        var b = BrouillonJournee()
        b.definirExtrasSymptomes(nausees: false, constipation: true, diarrhee: true, bristol: .nonRenseigne, notes: nil)
        XCTAssertTrue(b.symptomes.constipation)
        XCTAssertFalse(b.symptomes.diarrhee, "la constipation l'emporte")
        b.definirExtrasSymptomes(nausees: false, constipation: false, diarrhee: true, bristol: .nonRenseigne, notes: nil)
        XCTAssertTrue(b.symptomes.diarrhee)
    }

    func testLeTypeDeBristolNEstGardeQueSiIlEstCoherent() {
        func type(constipation: Bool, diarrhee: Bool, bristol: TypeBristol) -> TypeBristol {
            var b = BrouillonJournee()
            b.definirExtrasSymptomes(nausees: false, constipation: constipation, diarrhee: diarrhee, bristol: bristol, notes: nil)
            return b.symptomes.bristol
        }
        XCTAssertEqual(type(constipation: true, diarrhee: false, bristol: .type2), .type2)
        XCTAssertEqual(type(constipation: true, diarrhee: false, bristol: .type6), .nonRenseigne, "type de diarrhee, case constipation")
        XCTAssertEqual(type(constipation: false, diarrhee: true, bristol: .type6), .type6)
        XCTAssertEqual(type(constipation: false, diarrhee: false, bristol: .type2), .nonRenseigne, "aucune case : pas de type")
        XCTAssertEqual(type(constipation: true, diarrhee: true, bristol: .type6), .nonRenseigne, "les deux : seule la constipation reste, type 6 incoherent")
        XCTAssertEqual(type(constipation: true, diarrhee: false, bristol: .type4), .nonRenseigne, "type 4 jamais propose")
    }

    func testLesNauseesEtLesNotesSontGardees() {
        var b = BrouillonJournee()
        b.definirExtrasSymptomes(nausees: true, constipation: false, diarrhee: false, bristol: .nonRenseigne, notes: "Ballonnements")
        XCTAssertTrue(b.symptomes.nausees); XCTAssertEqual(b.symptomes.autres, "Ballonnements")
    }

    func testAuReposLaPrecisionEstEffacee() {
        var b = BrouillonJournee()
        b.definirContexte(activite: .repos, detail: "10 000 pas", medicamentPris: false, medicaments: nil, repasMatin: nil, repasMidi: nil, repasSoir: nil)
        XCTAssertNil(b.contexte.detailActivite)
        b.definirContexte(activite: .sport, detail: "Yoga", medicamentPris: true, medicaments: "Doliprane", repasMatin: "Porridge", repasMidi: nil, repasSoir: "Soupe")
        XCTAssertEqual(b.contexte.detailActivite, "Yoga")
        XCTAssertEqual(b.contexte.medicaments, "Doliprane"); XCTAssertEqual(b.contexte.repasSoir, "Soupe")
        b.definirContexte(activite: .marche, detail: "20 min", medicamentPris: false, medicaments: nil, repasMatin: nil, repasMidi: nil, repasSoir: nil)
        XCTAssertEqual(b.contexte.detailActivite, "20 min")
    }

    func testLeMoralLaGratitudeEtLesMesures() {
        var b = BrouillonJournee()
        b.definirMoral(humeur: .mauvaise, causes: [.stress, .autre], autres: "Dispute")
        b.definirGratitude("Merci")
        b.definirMesures(MesuresCorporelles(poidsKg: 60.5))
        XCTAssertEqual(b.psychologique.humeur.name, "MAUVAISE")
        XCTAssertEqual(b.psychologique.causes.map(\.name), ["STRESS", "AUTRE"])
        XCTAssertEqual(b.psychologique.autres, "Dispute"); XCTAssertEqual(b.psychologique.gratitude, "Merci")
        XCTAssertEqual(b.mesures.poidsKg, 60.5)
    }

    func testModifierPrerempliLaSaisieEtUnEtatAbsentPrendSaValeurParDefaut() {
        let jour = JourCalendaire(annee: 2024, mois: 3, jour: 10)
        let existante = JourneeJournal(id: 3, jour: jour, general: EtatGeneral(estFatiguee: true, douleur: 6),
                                       mesures: MesuresCorporelles(tailleCm: 70))
        let b = BrouillonJournee(existante)
        XCTAssertTrue(b.general.estFatiguee); XCTAssertEqual(b.general.douleur, 6); XCTAssertEqual(b.mesures.tailleCm, 70)
        XCTAssertEqual(b.psychologique.humeur.name, "BONNE", "etat moral absent : « Bonne », comme `loadExistingData` d'Android")
        XCTAssertEqual(b.contexte.activite?.name, "REPOS")
    }

    // MARK: - Intensite par zone

    func testFixerPuisRetirerUneIntensite() {
        var b = BrouillonJournee()
        b.definirIntensite(zone: .bassin, niveau: 5)
        XCTAssertEqual(b.intensite(de: .bassin), 5); XCTAssertEqual(b.general.douleur, 5)
        b.definirIntensite(zone: .bassin, niveau: 8)
        XCTAssertEqual(b.symptomes.douleurParZone.count, 1, "remplace, n'ajoute pas")
        XCTAssertEqual(b.general.douleur, 8)
        b.definirIntensite(zone: .bassin, niveau: 0)
        XCTAssertEqual(b.intensite(de: .bassin), 0); XCTAssertEqual(b.general.douleur, 0)
        XCTAssertTrue(b.symptomes.zones.isEmpty)
    }

    func testLOrdreDeSaisieEstConserveEtLeMaximumSuit() {
        var b = BrouillonJournee()
        b.definirIntensite(zone: .tete, niveau: 3)
        b.definirIntensite(zone: .bassin, niveau: 9)
        b.definirIntensite(zone: .seins, niveau: 4)
        b.definirIntensite(zone: .tete, niveau: 6) // modifier ne deplace pas
        XCTAssertEqual(b.symptomes.douleurParZone.map(\.zone.name), ["TETE", "BASSIN", "SEINS"])
        XCTAssertEqual(b.general.douleur, 9)
        b.definirIntensite(zone: .bassin, niveau: 0)
        XCTAssertEqual(b.general.douleur, 6, "le maximum est recalcule")
    }

    func testUneIntensiteHorsBornesEstUnRetrait() {
        var b = BrouillonJournee()
        b.definirIntensite(zone: .tete, niveau: 4)
        b.definirIntensite(zone: .tete, niveau: 11)
        XCTAssertEqual(b.intensite(de: .tete), 0)
        b.definirIntensite(zone: .tete, niveau: -2)
        XCTAssertTrue(b.symptomes.douleurParZone.isEmpty)
    }

    func testTypesDeBristolSelonLeTransit() {
        XCTAssertEqual(TypeBristol.types(constipation: false, diarrhee: false), [])
        XCTAssertEqual(TypeBristol.types(constipation: true, diarrhee: false), [.type1, .type2, .type3])
        XCTAssertEqual(TypeBristol.types(constipation: false, diarrhee: true), [.type5, .type6, .type7])
    }
}
