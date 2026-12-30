import XCTest
@testable import FemSante

@MainActor
final class ReglagesCycleTests: XCTestCase {

    private final class Stockage: ReglagesCycleSource, InvitationCycleSource {
        var valeur = ReglagesCycle()
        var vue = false
        func reglages() -> ReglagesCycle { valeur }
        func enregistrer(_ reglages: ReglagesCycle) { valeur = reglages }
        func invitationDejaVue() -> Bool { vue }
        func marquerInvitationVue() { vue = true }
    }
    private struct CalculVide: CalculCycle {
        func phase(joursRegles: Set<JourCalendaire>, cible: JourCalendaire, reglages: ReglagesCycle) -> PhaseCycle? { nil }
        func previsions(joursRegles: Set<JourCalendaire>, reglages: ReglagesCycle, horizon: Int) -> Set<JourCalendaire> { [] }
    }

    // MARK: - Reglages

    func testLecranPartDesValeursParDefautDAndroid() {
        let vm = ReglagesCycleViewModel(source: Stockage())
        XCTAssertEqual(vm.profil, .irregulier, "profil prudent tant que rien n'est choisi")
        XCTAssertEqual(vm.longueurCycle, 28)
        XCTAssertEqual(vm.longueurRegles, 5)
        XCTAssertFalse(vm.enregistre)
    }

    func testEnregistrerRendLeProfilRenseigne() {
        let stockage = Stockage()
        let vm = ReglagesCycleViewModel(source: stockage)
        vm.profil = .regulier; vm.longueurCycle = 30; vm.longueurRegles = 4
        XCTAssertFalse(stockage.valeur.estRenseigne, "rien n'est ecrit avant « Enregistrer »")
        vm.enregistrer()
        XCTAssertEqual(stockage.valeur, ReglagesCycle(profil: .regulier, longueurCycle: 30, longueurRegles: 4, estRenseigne: true))
        XCTAssertTrue(vm.enregistre)
    }

    func testEnregistrerSansRienChangerRenseigneQuandMemeLeProfil() {
        let stockage = Stockage()
        ReglagesCycleViewModel(source: stockage).enregistrer()
        XCTAssertTrue(stockage.valeur.estRenseigne, "choisir « irreguliers » explicitement compte comme une reponse")
        XCTAssertEqual(stockage.valeur.profil, .irregulier)
    }

    func testLesValeursHorsBornesSontRamenees() {
        let stockage = Stockage()
        stockage.valeur = ReglagesCycle(profil: .regulier, longueurCycle: 99, longueurRegles: 0, estRenseigne: true)
        let vm = ReglagesCycleViewModel(source: stockage)
        XCTAssertEqual(vm.longueurCycle, 40)
        XCTAssertEqual(vm.longueurRegles, 1)
        XCTAssertEqual(ReglagesCycle(longueurCycle: 5, longueurRegles: 50).borne().longueurCycle, 20)
        XCTAssertEqual(ReglagesCycle(longueurCycle: 5, longueurRegles: 50).borne().longueurRegles, 10)
        XCTAssertEqual(ReglagesCycle.longueursCycleAutorisees, 20...40)
        XCTAssertEqual(ReglagesCycle.longueursReglesAutorisees, 1...10)
    }

    func testLesLibellesDeProfilSontCeuxDAndroid() {
        XCTAssertEqual(ProfilCycle.allCases.map(\.libelle), ["Réguliers", "Irréguliers", "Absents ou sous pilule"])
    }

    // MARK: - Invitation

    private func calendrier(_ stockage: Stockage?) -> CalendrierViewModel {
        CalendrierViewModel(cycle: nil, journal: nil, reglages: stockage ?? Stockage(), calcul: CalculVide(), invitation: stockage)
    }

    func testLInvitationEstProposeeUneSeuleFois() {
        let stockage = Stockage()
        let vm = calendrier(stockage)
        vm.proposerInvitationSiBesoin()
        XCTAssertTrue(vm.invitationVisible)
        XCTAssertTrue(stockage.vue, "marquee vue des l'affichage, acceptee ou non")
        vm.invitationVisible = false // « Plus tard »
        vm.proposerInvitationSiBesoin()
        XCTAssertFalse(vm.invitationVisible, "pas de seconde invitation")
        let autreOuverture = calendrier(stockage)
        autreOuverture.proposerInvitationSiBesoin()
        XCTAssertFalse(autreOuverture.invitationVisible, "ni a la prochaine ouverture")
    }

    func testPasDInvitationSiLeProfilEstDejaRenseigne() {
        let stockage = Stockage()
        stockage.valeur.estRenseigne = true
        let vm = calendrier(stockage)
        vm.proposerInvitationSiBesoin()
        XCTAssertFalse(vm.invitationVisible)
        XCTAssertFalse(stockage.vue)
    }

    func testSansSourceDInvitationRienNEstPropose() {
        let vm = calendrier(nil)
        vm.proposerInvitationSiBesoin()
        XCTAssertFalse(vm.invitationVisible)
    }

    // MARK: - Trousseau

    func testLesReglagesEtLInvitationSontEffacesEnsemble() {
        let trousseau = TrousseauReglagesCycle(service: "fr.femsante.tests.invitation.\(UUID().uuidString)")
        addTeardownBlock { trousseau.effacer() }
        XCTAssertFalse(trousseau.invitationDejaVue())
        trousseau.marquerInvitationVue()
        XCTAssertTrue(trousseau.invitationDejaVue())
        trousseau.enregistrer(ReglagesCycle(profil: .regulier, estRenseigne: true))
        trousseau.effacer()
        XCTAssertFalse(trousseau.invitationDejaVue(), "une suppression de compte rend l'invitation")
        XCTAssertEqual(trousseau.reglages(), ReglagesCycle())
    }

    func testLesReglagesEnregistresChangentLesPrevisionsEtLaPhase() {
        // Le profil « regulier » active la prevision : le vrai calcul Kotlin, regles saisies il y a 28 jours.
        let debut = JourCalendaire(annee: 2024, mois: 1, jour: 1)
        let regles = Set((0..<5).map { debut.ajouter(jours: $0) } + (28..<33).map { debut.ajouter(jours: $0) } )
        let calcul = CalculCycleKotlin()
        XCTAssertTrue(calcul.previsions(joursRegles: regles, reglages: ReglagesCycle(profil: .irregulier, estRenseigne: true), horizon: 3).isEmpty)
        XCTAssertFalse(calcul.previsions(joursRegles: regles, reglages: ReglagesCycle(profil: .regulier, estRenseigne: true), horizon: 3).isEmpty)
        XCTAssertNil(calcul.phase(joursRegles: regles, cible: debut, reglages: ReglagesCycle(profil: .absentOuPilule, estRenseigne: true)))
    }
}
