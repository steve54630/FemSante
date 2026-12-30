import XCTest
@testable import FemSante

/// Recette du jour et micronutriments de la phase sur « Pour toi » : memes cas qu'Android (`DailyRecipeSelectorTest`,
/// `MicronutrientsForPhaseTest`), via la regle partagee `PhaseSelection`. Sources en memoire : rien n'est lu dans l'appli.
@MainActor
final class RecetteEtMicronutrimentsDuJourTests: XCTestCase {

    private struct Recettes: RecettesSource {
        let liste: [Recette]
        func toutes() -> [Recette] { liste }
        func recette(id: String) -> Recette? { liste.first { $0.id == id } }
    }
    private struct Fiches: MicronutrimentsSource {
        let liste: [Micronutriment]
        func fiches() -> [Micronutriment] { liste }
        func interactions() -> [InteractionMedicament] { [] }
    }
    private struct SaisieVide: SaisieDuJourSource {
        func saisieDuJour() async throws -> EntreeJournal? { nil }
    }
    private struct CatalogueVide: CatalogueSource {
        func catalogue() -> CatalogueKotlin { (try? CatalogueTags.decoder(Data("[]".utf8)))! }
    }

    private func recette(_ id: String, _ phase: String) -> Recette {
        Recette(id: id, categorie: .plat, titre: id, phases: [phase])
    }
    private func fiche(_ id: String, _ phases: [String]) -> Micronutriment {
        Micronutriment(id: id, nom: id, groupe: .mineral, unite: "mg",
                       apports: ApportsNutriment(femmes: "0", hommes: "0", enceintes: "0", allaitantes: "0"), phases: phases)
    }

    private var recettes: [Recette] { [recette("f1", "Folliculaire"), recette("l1", "Lutéale"), recette("f2", "Folliculaire")] }

    private func viewModel(phase: PhaseCycle?, jour: Int64 = 20683, recettes: [Recette]? = nil, fiches: [Micronutriment] = []) -> PourToiViewModel {
        PourToiViewModel(saisie: SaisieVide(), catalogue: CatalogueVide(),
                         recettes: Recettes(liste: recettes ?? self.recettes), micronutriments: Fiches(liste: fiches),
                         phase: { phase }, aujourdhui: { JourCalendaire(jourEpoch: jour) })
    }

    // MARK: - Recette du jour

    func testLaRecetteVientDeLaPhaseEtEstPersonnalisee() async {
        let vm = viewModel(phase: .folliculaire)
        await vm.rafraichir()
        XCTAssertEqual(vm.etat.recetteDuJour?.personnalisee, true)
        XCTAssertEqual(vm.etat.recetteDuJour?.recette.phases, ["Folliculaire"])
        XCTAssertEqual(vm.etat.phase, "folliculaire")
    }

    func testPhaseInconnueOuAbsenteBasculeEnRepliNonPersonnalise() async {
        for phase in [PhaseCycle.indeterminee, nil] {
            let vm = viewModel(phase: phase)
            await vm.rafraichir()
            XCTAssertNotNil(vm.etat.recetteDuJour)
            XCTAssertEqual(vm.etat.recetteDuJour?.personnalisee, false)
            XCTAssertNil(vm.etat.phase, "jamais une phase potentiellement fausse")
        }
    }

    func testAucuneRecetteDeLaPhaseBasculeEnRepli() async {
        let vm = viewModel(phase: .menstruelle, recettes: [recette("l1", "Lutéale")])
        await vm.rafraichir()
        XCTAssertEqual(vm.etat.recetteDuJour?.recette.id, "l1")
        XCTAssertEqual(vm.etat.recetteDuJour?.personnalisee, false)
    }

    func testCatalogueVideNaPasDeRecette() async {
        let vm = viewModel(phase: .folliculaire, recettes: [])
        await vm.rafraichir()
        XCTAssertNil(vm.etat.recetteDuJour)
    }

    func testUneRecetteDeuxJoursDeSuiteAlterne() async {
        let a = viewModel(phase: .folliculaire, jour: 100); await a.rafraichir()
        let b = viewModel(phase: .folliculaire, jour: 101); await b.rafraichir()
        XCTAssertEqual(a.etat.recetteDuJour?.recette.id, "f1")
        XCTAssertEqual(b.etat.recetteDuJour?.recette.id, "f2")
    }

    func testLaRecetteSuitLaDateDeLHorloge() async {
        var jour: Int64 = 100
        let vm = PourToiViewModel(saisie: SaisieVide(), catalogue: CatalogueVide(), recettes: Recettes(liste: recettes),
                                  phase: { .folliculaire }, aujourdhui: { JourCalendaire(jourEpoch: jour) })
        await vm.rafraichir()
        XCTAssertEqual(vm.etat.recetteDuJour?.recette.id, "f1")
        jour = 101
        await vm.rafraichir()
        XCTAssertEqual(vm.etat.recetteDuJour?.recette.id, "f2")
    }

    func testLaRecetteEstProposeeMemeSansSaisieDuJour() async {
        let vm = viewModel(phase: .luteale)
        await vm.rafraichir()
        XCTAssertFalse(vm.etat.aSaisieAujourdhui)
        XCTAssertEqual(vm.etat.recetteDuJour?.recette.id, "l1")
    }

    // MARK: - Micronutriments de la phase

    private var fiches: [Micronutriment] {
        [fiche("f1", ["Folliculaire"]), fiche("l1", ["Lutéale"]), fiche("t1", ["Toutes"]), fiche("n1", [])]
    }

    func testLesFichesDeLaPhaseEtToutesSontRetenuesJamaisUneNonTaguee() async {
        let vm = viewModel(phase: .folliculaire, fiches: fiches)
        await vm.rafraichir()
        XCTAssertEqual(vm.etat.micronutriments.map(\.id), ["f1", "t1"])
    }

    func testPhaseInconnueOuAbsenteDonneUneListeVideSansRepli() async {
        for phase in [PhaseCycle.indeterminee, nil] {
            let vm = viewModel(phase: phase, fiches: fiches)
            await vm.rafraichir()
            XCTAssertTrue(vm.etat.micronutriments.isEmpty)
        }
    }

    func testAucuneFicheTagueePourLaPhaseDonneUneListeVide() async {
        let vm = viewModel(phase: .luteale, fiches: [fiche("f1", ["Folliculaire"])])
        await vm.rafraichir()
        XCTAssertTrue(vm.etat.micronutriments.isEmpty)
    }

    // MARK: - Libelles et filtre « Ma phase » (regle partagee)

    func testLesLibellesDePhaseSontCeuxDAndroid() {
        XCTAssertEqual(PhaseCycle.menstruelle.libelleRecette, "Menstruelle")
        XCTAssertEqual(PhaseCycle.folliculaire.libelleRecette, "Folliculaire")
        XCTAssertEqual(PhaseCycle.ovulation.libelleRecette, "Ovulatoire")
        XCTAssertEqual(PhaseCycle.luteale.libelleRecette, "Lutéale")
        XCTAssertNil(PhaseCycle.indeterminee.libelleRecette)
    }

    func testLeFiltreMaPhaseGardeLaPhaseEtToutes() {
        let toutes = Recette(id: "t", categorie: .plat, titre: "t", phases: ["toutes"])
        let r = FiltreRecettes.filtrer(recettes + [toutes], categorie: nil, tags: [], phaseCourante: .luteale, phaseSeulement: true)
        XCTAssertEqual(r.map(\.id), ["l1", "t"])
    }
}
