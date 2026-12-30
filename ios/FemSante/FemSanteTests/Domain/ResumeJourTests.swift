import XCTest
import Shared
@testable import FemSante

/// Le resume du jour reprend les regles de `CalendarUtils` (Android), ligne par ligne.
final class ResumeJourTests: XCTestCase {

    private let jour = JourCalendaire(annee: 2024, mois: 3, jour: 10)

    private func entree(general: EtatGeneral? = nil, psycho: EtatPsychologique? = nil, symptomes: EtatSymptomes? = nil,
                        contexte: EtatContexte? = nil, mesures: MesuresCorporelles? = nil) -> JourneeJournal {
        JourneeJournal(id: 1, jour: jour, general: general, psychologique: psycho, symptomes: symptomes, contexte: contexte, mesures: mesures)
    }

    private func lignes(_ titre: String, _ e: JourneeJournal) -> [String] {
        ResumeJour(e).sections.first { $0.titre == titre }?.lignes ?? []
    }

    // MARK: - Structure

    func testLesSectionsSontCellesDAndroidEtLesMesuresSeMasquent() {
        XCTAssertEqual(ResumeJour(entree()).sections.map(\.titre), ["Corps & douleur", "Moral & sommeil", "Mode de vie"])
        XCTAssertEqual(ResumeJour(entree(mesures: MesuresCorporelles(poidsKg: 60))).sections.map(\.titre).last, "Mesures")
        XCTAssertEqual(ResumeJour(entree(mesures: MesuresCorporelles())).sections.count, 3, "mesures presentes mais toutes vides : pas de carte")
    }

    func testUneJourneeVideNAfficheQueLesLignesToujoursPresentes() {
        let e = entree()
        XCTAssertEqual(lignes("Corps & douleur", e), ["Douleur : aucune"])
        XCTAssertEqual(lignes("Moral & sommeil", e), ["Moral : —"])
        XCTAssertEqual(lignes("Mode de vie", e), ["Activité : Repos"])
    }

    // MARK: - Corps & douleur

    func testLaDouleurParZoneEstTrieeDeLaPlusForteALaMoinsForte() {
        let s = EtatSymptomes(douleurParZone: [(.tete, 3), (.bassin, 8), (.lombaires, 8)])
        XCTAssertEqual(lignes("Corps & douleur", entree(symptomes: s)).first, "Douleur : Bassin 8 · Lombaires 8 · Tête 3",
                       "a egalite, l'ordre de saisie est garde (tri stable)")
    }

    func testLAncienneListeDeZonesSertDeSecours() {
        XCTAssertEqual(lignes("Corps & douleur", entree(symptomes: EtatSymptomes(zones: [.seins, .hautDos]))).first, "Douleur : Seins, Haut du dos")
        XCTAssertEqual(lignes("Corps & douleur", entree(symptomes: EtatSymptomes())).first, "Douleur : aucune")
    }

    func testNauseesTransitEtNotes() {
        let s = EtatSymptomes(nausees: true, autres: "Ballonnements", constipation: true, diarrhee: true, bristol: .type2)
        XCTAssertEqual(lignes("Corps & douleur", entree(symptomes: s)), [
            "Douleur : aucune", "Nausées : oui",
            "Transit : constipation (type 2 : en forme de saucisse, grumeleuse) · diarrhée",
            "Notes : Ballonnements",
        ])
        XCTAssertEqual(lignes("Corps & douleur", entree(symptomes: EtatSymptomes(autres: "   "))), ["Douleur : aucune"], "notes blanches : masquees")
    }

    func testLeTypeDeBristolNEstMontreQueSiIlEstCoherent() {
        XCTAssertEqual(ResumeJour.transit(constipation: false, diarrhee: true, bristol: .type7), "diarrhée (type 7 : liquide, sans morceaux solides)")
        XCTAssertEqual(ResumeJour.transit(constipation: true, diarrhee: false, bristol: .type7), "constipation", "type 7 n'est pas un type de constipation")
        XCTAssertEqual(ResumeJour.transit(constipation: true, diarrhee: false, bristol: .type4), "constipation", "type 4 : aucun libelle")
        XCTAssertEqual(ResumeJour.transit(constipation: true, diarrhee: false, bristol: .nonRenseigne), "constipation")
        XCTAssertNil(ResumeJour.transit(constipation: false, diarrhee: false, bristol: .type2))
    }

    // MARK: - Moral & sommeil

    func testLeMoralEtSesCauses() {
        let p = EtatPsychologique(humeur: .mauvaise, causes: [.stress, .colere, .autre], autres: "Dispute")
        XCTAssertEqual(lignes("Moral & sommeil", entree(psycho: p)), ["Moral : Mauvaise", "Causes : Stress, Colere, Dispute"],
                       "« Colere » sans accent : c'est l'affichage d'Android (ecart signale)")
        let sansPrecision = EtatPsychologique(humeur: .moyenne, causes: [.tristesse, .autre])
        XCTAssertEqual(lignes("Moral & sommeil", entree(psycho: sansPrecision)), ["Moral : Moyenne", "Causes : Tristesse"])
        XCTAssertEqual(lignes("Moral & sommeil", entree(psycho: EtatPsychologique(humeur: .moyenne, causes: [.autre]))), ["Moral : Moyenne"], "« autre » seul, sans texte : rien")
    }

    func testUneBonneJourneeCacheLesCauses() {
        XCTAssertEqual(lignes("Moral & sommeil", entree(psycho: EtatPsychologique(humeur: .bonne, causes: [.stress]))), ["Moral : Bonne"])
    }

    func testFatigueSommeilEtGratitude() {
        let g = EtatGeneral(estFatiguee: true, coucherMinutes: 23 * 60 + 15, leverMinutes: 7 * 60 + 5)
        let p = EtatPsychologique(humeur: .bonne, gratitude: "Le soleil")
        XCTAssertEqual(lignes("Moral & sommeil", entree(general: g, psycho: p)),
                       ["Moral : Bonne", "Fatigue : oui", "Sommeil : 7 h 50 (23:15 → 07:05)", "Gratitude : Le soleil"])
    }

    func testLeSommeilGereLeMinuitEtExigeLesDeuxHeures() {
        func ligne(_ c: Int?, _ l: Int?) -> [String] { lignes("Moral & sommeil", entree(general: EtatGeneral(coucherMinutes: c, leverMinutes: l))) }
        XCTAssertEqual(ligne(60, 8 * 60), ["Moral : —", "Sommeil : 7 h 00 (01:00 → 08:00)"], "meme jour")
        XCTAssertEqual(ligne(7 * 60, 7 * 60), ["Moral : —", "Sommeil : 24 h 00 (07:00 → 07:00)"], "durees egales : 24 h, comme Android")
        XCTAssertEqual(ligne(22 * 60, nil), ["Moral : —"])
        XCTAssertEqual(ligne(nil, 7 * 60), ["Moral : —"])
    }

    // MARK: - Mode de vie

    func testActiviteTraitementEtRepas() {
        let c = EtatContexte(activite: .sport, detailActivite: "Yoga", medicamentPris: true, medicaments: "Ibuprofène",
                             repasMatin: "Porridge", repasMidi: "  ", repasSoir: "Soupe")
        XCTAssertEqual(lignes("Mode de vie", entree(contexte: c)),
                       ["Activité : Sport (Yoga)", "Traitement : oui (Ibuprofène)", "Matin : Porridge", "Soir : Soupe"])
    }

    func testLActiviteParDefautEstRepos() {
        XCTAssertEqual(lignes("Mode de vie", entree(contexte: EtatContexte(activite: nil))), ["Activité : Repos"])
        XCTAssertEqual(lignes("Mode de vie", entree(contexte: EtatContexte(activite: .marche))), ["Activité : Marche"])
        XCTAssertEqual(lignes("Mode de vie", entree(contexte: EtatContexte(medicamentPris: true, medicaments: ""))), ["Activité : Repos", "Traitement : oui"])
        XCTAssertEqual(lignes("Mode de vie", entree(contexte: EtatContexte(medicamentPris: false, medicaments: "Oublie"))), ["Activité : Repos"], "pas de traitement : liste ignoree")
    }

    // MARK: - Mesures

    func testLesMesuresSansDecimaleInutile() {
        let m = MesuresCorporelles(poidsKg: 60, tailleCm: 70.5, hanchesCm: nil, cuissesCm: 55, poitrineCm: 88.25, brasCm: 28)
        XCTAssertEqual(lignes("Mesures", entree(mesures: m)), ["Poids 60 kg · Taille 70.5 cm · Cuisses 55 cm · Poitrine 88.25 cm · Bras 28 cm"])
    }

    // MARK: - Enums partages avec Android

    func testChaqueZoneDeDouleurDAndroidADeLibelle() {
        XCTAssertEqual(PainZone.entries.count, 10)
        for zone in PainZone.entries { XCTAssertNotNil(zone.libelle, "libelle manquant pour la zone « \(zone.name) » ajoutee par Android") }
    }

    func testLesNomsEnBaseRetrouventLesEnumsKotlin() {
        XCTAssertEqual(PainZone.depuis(nom: "HAUT_DOS")?.name, "HAUT_DOS")
        XCTAssertNil(PainZone.depuis(nom: "INCONNUE"))
        XCTAssertEqual(DayQuality.depuis(nom: "MAUVAISE")?.name, "MAUVAISE")
        XCTAssertEqual(DifficultyCause.depuis(nom: "COLERE")?.name, "COLERE")
        XCTAssertEqual(PhysicalActivity.depuis(nom: "SPORT")?.name, "SPORT")
        XCTAssertEqual(TypeBristol.type3.numero, 3)
        XCTAssertEqual(TypeBristol.allCases.count, 8)
    }
}
