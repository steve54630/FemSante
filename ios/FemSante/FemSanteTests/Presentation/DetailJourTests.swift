import XCTest
@testable import FemSante

@MainActor
final class DetailJourTests: XCTestCase {

    private func jour(_ iso: String) -> JourCalendaire { JourCalendaire(iso: iso)! }

    /// Cycle en memoire qui garde ce qu'on y ecrit.
    private final class CycleMemoire: CycleSource {
        var jours: [JourCalendaire: JourCycle] = [:]
        var echec = false
        func joursRegles() -> Set<JourCalendaire> { Set(jours.values.filter(\.estRegles).map(\.jour)) }
        func joursSaisis() -> Set<JourCalendaire> { Set(jours.keys) }
        func jour(_ jour: JourCalendaire) -> JourCycle? { jours[jour] }
        func enregistrer(_ jour: JourCycle) throws {
            if echec { throw ErreurBase.requete("boum") }
            jours[jour.jour] = jour
        }
        func supprimer(_ jour: JourCalendaire) throws { jours[jour] = nil }
    }
    private struct Reglages: ReglagesCycleSource {
        var valeur = ReglagesCycle(profil: .regulier, estRenseigne: true)
        func reglages() -> ReglagesCycle { valeur }
        func enregistrer(_ r: ReglagesCycle) {}
    }
    private struct Calcul: CalculCycle {
        var phase: PhaseCycle? = .folliculaire
        var prevues: Set<JourCalendaire> = []
        func phase(joursRegles: Set<JourCalendaire>, cible: JourCalendaire, reglages: ReglagesCycle) -> PhaseCycle? { phase }
        func previsions(joursRegles: Set<JourCalendaire>, reglages: ReglagesCycle, horizon: Int) -> Set<JourCalendaire> { prevues }
    }

    private func vm(_ iso: String = "2024-03-10", cycle: CycleMemoire = CycleMemoire(), reglages: Reglages = Reglages(),
                    calcul: Calcul = Calcul(), compte: Bool = true) -> DetailJourViewModel {
        let v = DetailJourViewModel(jour: jour(iso), cycle: cycle, reglages: reglages, calcul: calcul, peutEnregistrer: compte)
        v.charger()
        return v
    }

    func testLeTitreEstLaDateEnToutesLettres() {
        XCTAssertEqual(vm("2024-03-10").titre, "Dimanche 10 mars 2024")
        XCTAssertEqual(vm("2026-12-30").titre, "Mercredi 30 décembre 2026")
        XCTAssertEqual(vm("2024-02-29").titre, "Jeudi 29 février 2024")
    }

    func testUnJourSansSaisieEstVide() {
        let v = vm()
        XCTAssertFalse(v.estRegles); XCTAssertNil(v.flux); XCTAssertFalse(v.spotting); XCTAssertFalse(v.previsionAffichee)
    }

    func testChaqueChangementEstEnregistreTouteDeSuite() {
        let cycle = CycleMemoire()
        let v = vm(cycle: cycle)
        v.definirRegles(true)
        XCTAssertEqual(cycle.jours[jour("2024-03-10")], JourCycle(jour: jour("2024-03-10"), estRegles: true))
        v.basculerFlux(.abondant)
        XCTAssertEqual(cycle.jours[jour("2024-03-10")]?.flux, .abondant)
        v.definirSpotting(true)
        XCTAssertEqual(cycle.jours[jour("2024-03-10")]?.spotting, true)
        XCTAssertEqual(v.flux, .abondant); XCTAssertTrue(v.estRegles)
    }

    func testToucherLaPuceDuFluxDeNouveauLaDecoche() {
        let v = vm(); v.definirRegles(true)
        v.basculerFlux(.leger); XCTAssertEqual(v.flux, .leger)
        v.basculerFlux(.moyen); XCTAssertEqual(v.flux, .moyen, "une seule puce a la fois")
        v.basculerFlux(.moyen); XCTAssertNil(v.flux)
    }

    func testDecocherLesReglesEfface_leFluxMaisGardeLeSpotting() {
        let cycle = CycleMemoire(); let v = vm(cycle: cycle)
        v.definirRegles(true); v.basculerFlux(.moyen); v.definirSpotting(true)
        v.definirRegles(false)
        XCTAssertNil(v.flux, "le flux n'a de sens que pendant les regles")
        XCTAssertTrue(v.spotting)
        XCTAssertEqual(cycle.jours[jour("2024-03-10")]?.estRegles, false)
    }

    func testToutDecocheResteEnregistreCommeChoixExplicite() {
        let cycle = CycleMemoire(); let v = vm(cycle: cycle)
        v.definirSpotting(true); v.definirSpotting(false)
        XCTAssertEqual(cycle.jours[jour("2024-03-10")], JourCycle(jour: jour("2024-03-10")), "ligne conservee, tout a faux")
    }

    func testUnJourPrevuEstPrecocheSansRienEcrire() {
        let cycle = CycleMemoire()
        let v = vm(cycle: cycle, calcul: Calcul(prevues: [jour("2024-03-10")]))
        XCTAssertTrue(v.estRegles); XCTAssertTrue(v.previsionAffichee)
        XCTAssertTrue(cycle.jours.isEmpty, "opt-out : rien n'est ecrit avant un geste")
    }

    func testDecocherUnJourPrevuEnregistreLeRefusEtLaPrevisionDisparait() {
        let cycle = CycleMemoire()
        let v = vm(cycle: cycle, calcul: Calcul(prevues: [jour("2024-03-10")]))
        v.definirRegles(false)
        XCTAssertFalse(v.estRegles); XCTAssertFalse(v.previsionAffichee)
        XCTAssertEqual(cycle.jours[jour("2024-03-10")]?.estRegles, false)
        v.charger()
        XCTAssertFalse(v.estRegles, "le jour est traite : il ne redevient pas prevu")
    }

    func testConfirmerUnJourPrevuEnregistreLesRegles() {
        let cycle = CycleMemoire()
        let v = vm(cycle: cycle, calcul: Calcul(prevues: [jour("2024-03-10")]))
        v.basculerFlux(.leger) // un geste sur un autre controle confirme le jour coche
        XCTAssertEqual(cycle.jours[jour("2024-03-10")]?.estRegles, true)
        XCTAssertEqual(cycle.jours[jour("2024-03-10")]?.flux, .leger)
    }

    func testSansCompteRienNEstEcrit() {
        let cycle = CycleMemoire()
        let v = vm(cycle: cycle, compte: false)
        v.definirRegles(true)
        XCTAssertTrue(cycle.jours.isEmpty)
    }

    func testUnEchecDEnregistrementEstSignale() {
        let cycle = CycleMemoire(); cycle.echec = true
        let v = vm(cycle: cycle)
        v.definirRegles(true)
        XCTAssertNotNil(v.erreur)
        XCTAssertFalse(v.estRegles, "l'ecran reflete la base : la saisie n'a pas eu lieu")
        cycle.echec = false
        v.definirRegles(true)
        XCTAssertNil(v.erreur)
    }

    func testLaPhaseNEstAfficheeQueSiLeProfilEstRenseigne() {
        XCTAssertEqual(vm(calcul: Calcul(phase: .luteale)).libellePhase, "Phase estimée : Lutéale")
        XCTAssertEqual(vm(calcul: Calcul(phase: .ovulation)).libellePhase, "Phase estimée : Ovulation")
        XCTAssertEqual(vm(calcul: Calcul(phase: .indeterminee)).libellePhase, "Phase estimée : Indéterminée")
        XCTAssertNil(vm(reglages: Reglages(valeur: ReglagesCycle())).libellePhase, "profil jamais renseigne")
        XCTAssertNil(vm(calcul: Calcul(phase: nil)).libellePhase, "profil absent ou pilule : aucune phase")
    }

    func testLaPhaseSeMetAJourApresLaSaisie() {
        // Avec le vrai calcul Kotlin : regles saisies le 1er, phase du 3 = menstruelle.
        let cycle = CycleMemoire()
        let v = DetailJourViewModel(jour: jour("2024-01-03"), cycle: cycle, reglages: Reglages(), calcul: CalculCycleKotlin(), peutEnregistrer: true)
        v.charger()
        XCTAssertNotEqual(v.phase, .menstruelle)
        let debut = DetailJourViewModel(jour: jour("2024-01-01"), cycle: cycle, reglages: Reglages(), calcul: CalculCycleKotlin(), peutEnregistrer: true)
        debut.definirRegles(true)
        v.charger()
        XCTAssertEqual(v.phase, .menstruelle)
    }

    func testLesPrevisionsDeLaGrilleEtDuDetailSontLesMemes() {
        let cycle = CycleMemoire()
        cycle.jours[jour("2024-03-01")] = JourCycle(jour: jour("2024-03-01"), estRegles: true)
        cycle.jours[jour("2024-03-29")] = JourCycle(jour: jour("2024-03-29"), estRegles: false)
        let calcul = Calcul(prevues: [jour("2024-03-28"), jour("2024-03-29")])
        XCTAssertEqual(PrevisionsRegles.jours(cycle: cycle, reglages: ReglagesCycle(), calcul: calcul), [jour("2024-03-28")])
        XCTAssertTrue(PrevisionsRegles.jours(cycle: nil, reglages: ReglagesCycle(), calcul: calcul).isEmpty)
    }
}
