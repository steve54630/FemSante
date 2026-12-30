import XCTest
@testable import FemSante

/// Miroir de `ShoppingListBuilderTest` (Android), plus la persistance et le ViewModel de la liste.
@MainActor
final class ListeCoursesTests: XCTestCase {

    private func ing(_ nom: String, _ quantite: String?, _ unite: String?) -> IngredientRecette {
        IngredientRecette(nom: nom, quantite: quantite, unite: unite, note: nil, section: nil)
    }

    private func recette(_ id: String, _ ingredients: [IngredientRecette]) -> Recette {
        Recette(id: id, categorie: .plat, titre: id, ingredients: ingredients)
    }

    private func sel(_ recette: Recette, _ nombre: Int = 1) -> SelectionRecette {
        SelectionRecette(recette: recette, nombre: nombre)
    }

    // MARK: - Builder

    func testAdditionneLesQuantitesDeMemeUnite() {
        let a = recette("a", [ing("Farine de sarrasin", "45", "g")])
        let b = recette("b", [ing("Farine de sarrasin", "45", "g")])
        let article = ListeCoursesBuilder.construire([sel(a), sel(b)]).first!.articles.first!
        XCTAssertEqual(article.nom, "Farine de sarrasin")
        XCTAssertEqual(article.quantites, ["90 g"])
    }

    func testRealiserUneRecettePlusieursFoisMultiplieSesQuantites() {
        let veloute = recette("veloute", [ing("Épinards", "250", "g")])
        XCTAssertEqual(ListeCoursesBuilder.construire([sel(veloute, 2)])[0].articles[0].quantites, ["500 g"])
    }

    func testLeMultiplicateurSeCombineEntreRecettes() {
        let a = recette("a", [ing("Farine de sarrasin", "100", "g")])
        let b = recette("b", [ing("Farine de sarrasin", "50", "g")])
        // a realisee 2 fois (200 g) + b une fois (50 g) = 250 g
        XCTAssertEqual(ListeCoursesBuilder.construire([sel(a, 2), sel(b, 1)])[0].articles[0].quantites, ["250 g"])
    }

    func testListeLesUnitesDifferentesCoteACote() {
        let a = recette("a", [ing("Épinards", "250", "g")])
        let b = recette("b", [ing("Épinards", "3", "poignée")])
        let article = ListeCoursesBuilder.construire([sel(a), sel(b)])[0].articles[0]
        XCTAssertEqual(article.quantites, ["250 g", "3 poignée"])
        XCTAssertEqual(article.rayon, .fruitsLegumes)
    }

    func testUnIngredientSansQuantiteEstListeSansQuantiteEtNonMultiplie() {
        let a = recette("a", [ing("Sel, poivre", nil, nil)])
        let article = ListeCoursesBuilder.construire([sel(a, 3)])[0].articles[0]
        XCTAssertTrue(article.quantites.isEmpty)
        XCTAssertEqual(article.rayon, .epices)
    }

    func testLEauEstExclue() {
        let a = recette("a", [ing("Eau", "30", "cl"), ing("Carottes", "3", "pièce")])
        let noms = ListeCoursesBuilder.construire([sel(a)]).flatMap(\.articles).map(\.nom)
        XCTAssertFalse(noms.contains("Eau"))
        XCTAssertTrue(noms.contains("Carottes"))
    }

    func testLesSectionsSuiventLeParcoursMagasin() {
        let a = recette("a", [ing("Sel", nil, nil), ing("Carottes", "2", "pièce"), ing("Farine de sarrasin", "100", "g")])
        XCTAssertEqual(ListeCoursesBuilder.construire([sel(a)]).map(\.rayon), [.fruitsLegumes, .epicerieSeche, .epices])
    }

    func testLesDemiQuantitesRestentLisibles() {
        let a = recette("a", [ing("Avocat", "0.25", "pièce")])
        let b = recette("b", [ing("Avocat", "0.25", "pièce")])
        XCTAssertEqual(ListeCoursesBuilder.construire([sel(a), sel(b)])[0].articles[0].quantites, ["0.5 pièce"])
    }

    func testListeVideSansRecetteSelectionnee() {
        XCTAssertTrue(ListeCoursesBuilder.construire([]).isEmpty)
    }

    func testLaVirguleDecimaleEstComprise() {
        let a = recette("a", [ing("Avocat", "0,5", "pièce")])
        XCTAssertEqual(ListeCoursesBuilder.construire([sel(a)])[0].articles[0].quantites, ["0.5 pièce"])
    }

    func testUnAlimentInconnuVaDansAutre() {
        XCTAssertEqual(RayonClassifier.rayon(pour: "Truc introuvable"), .autre)
        XCTAssertEqual(RayonClassifier.rayon(pour: "Carottes"), .fruitsLegumes)
    }

    // MARK: - Store

    private func nouveauStore() -> (ListeCoursesStore, UserDefaults) {
        let nom = "test.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: nom)!
        addTeardownBlock { defaults.removePersistentDomain(forName: nom) }
        return (ListeCoursesStore(defaults: defaults), defaults)
    }

    func testAjouterNeDoublonnePasEtGardeLOrdre() {
        let (store, _) = nouveauStore()
        store.ajouter("b"); store.ajouter("a"); store.ajouter("b")
        XCTAssertEqual(store.selections.map(\.id), ["b", "a"])
        XCTAssertEqual(store.selections.map(\.nombre), [1, 1])
    }

    func testUnNombreInferieurOuEgalAZeroRetireLaRecette() {
        let (store, _) = nouveauStore()
        store.ajouter("a"); store.fixerNombre("a", 3)
        XCTAssertEqual(store.selections.first?.nombre, 3)
        store.fixerNombre("a", 0)
        XCTAssertTrue(store.selections.isEmpty)
    }

    func testLaListeSurvitAUnRedemarrage() {
        let (store, defaults) = nouveauStore()
        store.ajouter("a"); store.fixerNombre("a", 2); store.fixerCoche("Sel", true)
        let relu = ListeCoursesStore(defaults: defaults)
        XCTAssertEqual(relu.selections, [SelectionStockee(id: "a", nombre: 2)])
        XCTAssertEqual(relu.coches, ["Sel"])
    }

    func testViderEffaceRecettesEtCoches() {
        let (store, defaults) = nouveauStore()
        store.ajouter("a"); store.fixerCoche("Sel", true)
        store.vider()
        XCTAssertTrue(store.selections.isEmpty)
        XCTAssertTrue(ListeCoursesStore(defaults: defaults).coches.isEmpty)
    }

    // MARK: - ViewModel

    private struct SourceFixe: RecettesSource {
        let liste: [Recette]
        func toutes() -> [Recette] { liste }
        func recette(id: String) -> Recette? { liste.first { $0.id == id } }
    }

    func testLeViewModelCalculeProgressionEtLibelles() {
        let (store, _) = nouveauStore()
        let a = recette("a", [ing("Carottes", "3", "pièce"), ing("Sel", nil, nil)])
        store.ajouter("a"); store.fixerCoche("Carottes", true)
        let vm = ListeCoursesViewModel(liste: store, recettes: SourceFixe(liste: [a]))
        XCTAssertEqual(vm.libelleNombreRecettes, "1 recette(s)")
        XCTAssertEqual(vm.libelleProgression, "1 / 2 pris")
        XCTAssertFalse(vm.estVide)
    }

    func testUnNomCochePourUneRecetteRetireeNEstPasComptePris() {
        let (store, _) = nouveauStore()
        let a = recette("a", [ing("Carottes", "3", "pièce")])
        store.ajouter("a"); store.fixerCoche("Poivre", true) // aucun ingredient « Poivre » aujourd'hui
        let vm = ListeCoursesViewModel(liste: store, recettes: SourceFixe(liste: [a]))
        XCTAssertEqual(vm.nombrePris, 0)
    }

    func testLesSelectionsFantomesSontNettoyees() {
        let (store, _) = nouveauStore()
        store.ajouter("disparue")
        let vm = ListeCoursesViewModel(liste: store, recettes: SourceFixe(liste: []))
        XCTAssertTrue(store.selections.isEmpty)
        XCTAssertTrue(vm.estVide)
    }

    func testIncrementerEtDecrementer() {
        let (store, _) = nouveauStore()
        let a = recette("a", [ing("Carottes", "3", "pièce")])
        store.ajouter("a")
        let vm = ListeCoursesViewModel(liste: store, recettes: SourceFixe(liste: [a]))
        vm.incrementer(vm.recettesChoisies[0])
        XCTAssertEqual(vm.recettesChoisies[0].nombre, 2)
        vm.decrementer(vm.recettesChoisies[0]); vm.decrementer(vm.recettesChoisies[0])
        XCTAssertTrue(vm.estVide)
    }
}
