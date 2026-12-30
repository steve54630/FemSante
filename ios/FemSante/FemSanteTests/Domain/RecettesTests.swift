import XCTest
@testable import FemSante

/// Miroir de `RecipeFilterTest` et `RecipeJsonParsingTest` (Android). Le fixture
/// `recipes_sample.json` est une copie de celui d'Android ; si l'un change, l'autre aussi.
@MainActor
final class RecettesTests: XCTestCase {

    // MARK: - Lecture du JSON

    private func echantillon() throws -> [Recette] {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "recipes_sample", withExtension: "json"))
        return try RecettesJSON.decoder(Data(contentsOf: url))
    }

    func testLEchantillonSeLitEntierement() throws {
        let recettes = try echantillon()
        XCTAssertEqual(recettes.map(\.id), ["sample_breakfast", "sample_dessert"])
        XCTAssertEqual(recettes[0].categorie, .breakfast)
        XCTAssertEqual(recettes[0].ingredients.count, 2)
        XCTAssertEqual(recettes[0].ingredients[0].note, "ou surgelées")
        XCTAssertNil(recettes[0].ingredients[1].quantite)
        XCTAssertEqual(recettes[0].etapes, ["Mélanger.", "Laisser reposer."])
        XCTAssertEqual(recettes[0].phases, ["Folliculaire"])
    }

    func testPremiumAbsentVautPremiumEtFalseExplicitResteGratuit() throws {
        let recettes = try echantillon()
        XCTAssertFalse(recettes[0].estPremium)  // "premium": false
        XCTAssertTrue(recettes[1].estPremium)   // champ absent
    }

    func testChampsOptionnelsAbsentsPrennentLeurValeurParDefaut() throws {
        let dessert = try echantillon()[1]
        XCTAssertNil(dessert.portions)
        XCTAssertNil(dessert.minutesPreparation)
        XCTAssertNil(dessert.conseilNutrition)
        XCTAssertEqual(dessert.tags, [])
    }

    func testJSONVideOuBlancDonneUnCatalogueVide() throws {
        XCTAssertEqual(try RecettesJSON.decoder(Data()), [])
        XCTAssertEqual(try RecettesJSON.decoder(Data("  \n".utf8)), [])
        XCTAssertEqual(RecettesJSON.decoderOuVide(nil), [])
        XCTAssertEqual(RecettesJSON.decoderOuVide(Data("pas du json".utf8)), [])
    }

    func testCategorieInconnueRefuseLaListe() {
        let json = #"[{"id":"x","category":"GOUTER","title":"X"}]"#
        XCTAssertThrowsError(try RecettesJSON.decoder(Data(json.utf8)))
    }

    func testLigneMeta() throws {
        let recettes = try echantillon()
        XCTAssertEqual(recettes[0].ligneMeta, "5 min · Petit-déjeuner")
        XCTAssertEqual(recettes[1].ligneMeta, "Dessert") // aucune duree
    }

    // MARK: - Filtre

    private func recette(_ id: String, _ categorie: CategorieRecette, _ phase: String, _ tags: [String]) -> Recette {
        Recette(id: id, categorie: categorie, titre: id, phases: [phase], tags: tags)
    }

    private lazy var veloute = recette("veloute", .entree, "Menstruelle", ["Sans gluten", "Végétalien"])
    private lazy var houmous = recette("houmous", .entree, "Folliculaire", ["Sans gluten", "Express"])
    private lazy var fondant = recette("fondant", .dessert, "Menstruelle", ["Sans gluten"])
    private var catalogue: [Recette] { [veloute, houmous, fondant] }

    private func filtrer(categorie: CategorieRecette? = nil, tags: Set<String> = [],
                         phase: PhaseCycle? = nil, phaseSeulement: Bool = false) -> [Recette] {
        FiltreRecettes.filtrer(catalogue, categorie: categorie, tags: tags, phaseCourante: phase, phaseSeulement: phaseSeulement)
    }

    func testSansFiltreRenvoieTout() { XCTAssertEqual(filtrer(), catalogue) }

    func testFiltreParCategorie() { XCTAssertEqual(filtrer(categorie: .entree), [veloute, houmous]) }

    func testUnTagNeGardeQueLesRecettesQuiLePortent() { XCTAssertEqual(filtrer(tags: ["Express"]), [houmous]) }

    func testPlusieursTagsFonctionnentEnET() {
        XCTAssertEqual(filtrer(tags: ["Sans gluten", "Végétalien"]), [veloute])
    }

    func testLesTagsIgnorentLaCasse() { XCTAssertEqual(filtrer(tags: ["express"]), [houmous]) }

    func testMaPhaseNeGardeQueLaPhaseCourante() {
        XCTAssertEqual(filtrer(phase: .menstruelle, phaseSeulement: true), [veloute, fondant])
    }

    func testMaPhaseAvecPhaseInconnueEstIgnoree() {
        XCTAssertEqual(filtrer(phase: .indeterminee, phaseSeulement: true), catalogue)
        XCTAssertEqual(filtrer(phase: nil, phaseSeulement: true), catalogue)
    }

    func testUneRecetteToutesPhasesConvientPartout() {
        let partout = recette("partout", .plat, "Toutes", [])
        let resultat = FiltreRecettes.filtrer([partout], categorie: nil, tags: [], phaseCourante: .luteale, phaseSeulement: true)
        XCTAssertEqual(resultat, [partout])
    }

    func testCombinaisonCategoriePhaseEtTag() {
        XCTAssertEqual(filtrer(categorie: .entree, tags: ["Express"], phase: .folliculaire, phaseSeulement: true), [houmous])
    }

    func testAucuneCorrespondanceRenvoieUneListeVide() {
        XCTAssertTrue(filtrer(categorie: .dessert, tags: ["Express"]).isEmpty)
    }

    // MARK: - ViewModel

    private struct SourceFixe: RecettesSource {
        let liste: [Recette]
        func toutes() -> [Recette] { liste }
        func recette(id: String) -> Recette? { liste.first { $0.id == id } }
    }

    func testViewModelCompteTousLesFiltresActifs() {
        let vm = RecettesViewModel(source: SourceFixe(liste: catalogue), acces: AccesContenuStore(), phase: .menstruelle)
        XCTAssertEqual(vm.libelleBoutonFiltres, "Filtres")
        vm.categorie = .entree
        vm.phaseSeulement = true
        vm.tagsSelectionnes = ["Sans gluten"]
        XCTAssertEqual(vm.nombreFiltresActifs, 3)
        XCTAssertEqual(vm.libelleBoutonFiltres, "Filtres (3)")
        XCTAssertEqual(vm.recettes, [veloute])
    }

    func testViewModelMaPhaseNEstPasProposeeSiPhaseInconnue() {
        let vm = RecettesViewModel(source: SourceFixe(liste: catalogue), acces: AccesContenuStore(), phase: .indeterminee)
        XCTAssertFalse(vm.phaseDisponible)
        vm.phaseSeulement = true
        XCTAssertEqual(vm.nombreFiltresActifs, 0)
    }

    func testViewModelApercuTientCompteDeLaCategorieEtDeLaPhase() {
        let vm = RecettesViewModel(source: SourceFixe(liste: catalogue), acces: AccesContenuStore(), phase: .menstruelle)
        vm.categorie = .entree
        XCTAssertEqual(vm.apercu(tags: ["Sans gluten"]), 2)
        XCTAssertEqual(vm.apercu(tags: ["Express"]), 1)
        XCTAssertEqual(vm.recettes.count, 2) // l'apercu ne modifie rien
    }

    func testViewModelReinitialiserRemetToutAZero() {
        let vm = RecettesViewModel(source: SourceFixe(liste: catalogue), acces: AccesContenuStore(), phase: .menstruelle)
        vm.categorie = .dessert; vm.phaseSeulement = true; vm.tagsSelectionnes = ["Express"]
        vm.reinitialiserFiltres()
        XCTAssertEqual(vm.nombreFiltresActifs, 0)
        XCTAssertEqual(vm.recettes, catalogue)
    }

    func testPremiumSansAccesEstVerrouille() throws {
        let gratuite = try echantillon()[0], payante = try echantillon()[1]
        let acces = AccesContenuStore(aAcces: false)
        let sans = RecettesViewModel(source: SourceFixe(liste: []), acces: acces)
        XCTAssertFalse(sans.estVerrouillee(gratuite))
        XCTAssertTrue(sans.estVerrouillee(payante))
        acces.aAcces = true
        XCTAssertFalse(sans.estVerrouillee(payante))
    }
}
