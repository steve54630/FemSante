import XCTest
@testable import FemSante

/// Boite a outils : lecture de `toolbox.json` et `plants.json` (fixtures copiees d'Android), filtre du
/// lexique, regroupement par categorie, et garde-fous sur les donnees de production.
@MainActor
final class BoiteAOutilsTests: XCTestCase {
    private func donnees(_ nom: String) throws -> Data {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: nom, withExtension: "json"))
        return try Data(contentsOf: url)
    }

    private func fiches() throws -> [FicheNaturo] { NaturoJSON.fiches(try donnees("toolbox_sample")) }
    private func plantes() throws -> [Plante] { NaturoJSON.plantes(try donnees("plants_sample")) }

    // MARK: - Fiches

    func testLesFichesValidesSontLuesEtLesInvalidesIgnorees() throws {
        let fiches = try fiches()
        XCTAssertEqual(fiches.map(\.id), ["massage_test", "phyto_test"], "categorie inconnue et titre absent : ignorees")
        let massage = try XCTUnwrap(fiches.first)
        XCTAssertEqual(massage.categorie, .massage)
        XCTAssertFalse(massage.auteur.nom.isEmpty)
    }

    func testJSONIllisibleOuAbsentDonneUneListeVide() {
        XCTAssertTrue(NaturoJSON.fiches(Data("pas du json".utf8)).isEmpty)
        XCTAssertTrue(NaturoJSON.fiches(nil).isEmpty)
        XCTAssertTrue(NaturoJSON.plantes(Data("[".utf8)).isEmpty)
        XCTAssertTrue(NaturoJSON.plantes(nil).isEmpty)
    }

    func testTitreLatinEtDetailsDUnElement() {
        let element = ElementNaturo(nom: "Menthe poivrée", nomLatin: "Mentha x piperita", proprietes: [], contreIndications: [])
        XCTAssertEqual(element.titre, "Menthe poivrée (Mentha x piperita)")
        XCTAssertEqual(ElementNaturo(nom: "Huile", nomLatin: nil, proprietes: [], contreIndications: []).titre, "Huile")
    }

    // MARK: - Sections

    func testLesSectionsSuiventLOrdreDesCategoriesEtLeLexiqueFermePhyto() throws {
        let sections = SectionsNaturo.construire(try fiches().reversed())
        XCTAssertEqual(sections.map(\.categorie), [.massage, .phytotherapie], "ordre de l'enum, pas du fichier ; categories vides omises")
        XCTAssertEqual(sections.filter(\.avecLexique).map(\.categorie), [.phytotherapie])
    }

    // MARK: - Plantes

    func testLesPlantesValidesSontLuesEtLesCategoriesInconnuesRetirees() throws {
        let plantes = try plantes()
        XCTAssertEqual(plantes.map(\.id), ["plante_complete", "plante_minimale", "plante_stress"])
        let complete = try XCTUnwrap(plantes.first)
        XCTAssertEqual(complete.categories, [.digestionTransit, .reglesCycle])
        XCTAssertEqual(complete.doseMaxParJour, "3g")
        let minimale = plantes[1]
        XCTAssertNil(minimale.nomLatin)
        XCTAssertNil(minimale.doseMaxParJour)
        XCTAssertTrue(minimale.categories.isEmpty)
    }

    func testFiltreParCategorieExigeToutesLesCategoriesCochees() throws {
        let plantes = try plantes()
        XCTAssertEqual(FiltrePlantes.filtrer(plantes, categories: [.digestionTransit]).map(\.id), ["plante_complete"])
        XCTAssertEqual(FiltrePlantes.filtrer(plantes, categories: [.digestionTransit, .reglesCycle]).map(\.id), ["plante_complete"])
        XCTAssertTrue(FiltrePlantes.filtrer(plantes, categories: [.digestionTransit, .stressSommeil]).isEmpty, "ET, pas OU")
        XCTAssertEqual(FiltrePlantes.filtrer(plantes, categories: []).count, 3)
    }

    func testRechercheInsensibleAuxAccentsEtALaCasse() throws {
        let plantes = try plantes()
        XCTAssertEqual(FiltrePlantes.filtrer(plantes, categories: [], recherche: "COMPLETE").map(\.id), ["plante_complete"])
        XCTAssertEqual(FiltrePlantes.filtrer(plantes, categories: [], recherche: "  stress ").map(\.id), ["plante_stress"])
        XCTAssertEqual(FiltrePlantes.filtrer(plantes, categories: [.stressSommeil], recherche: "complete").count, 0, "les deux criteres se combinent")
    }

    func testCategoriesDisponiblesDansLOrdreDeDeclaration() throws {
        XCTAssertEqual(FiltrePlantes.categories(de: try plantes()), [.digestionTransit, .reglesCycle, .stressSommeil])
    }

    func testLeLexiqueEstAlphabetiqueSansTenirCompteDesAccents() {
        func plante(_ nom: String) -> Plante {
            Plante(id: nom, nom: nom, nomLatin: nil, symptomePrincipal: "", symptomesCibles: [], partiesUtilisees: [],
                   proprietes: [], formesGaleniques: [], doseMaxParJour: nil, contreIndications: [], categories: [])
        }
        let tri = FiltrePlantes.alphabetique([plante("Sauge"), plante("Écorce"), plante("Anis"), plante("Zeste")])
        XCTAssertEqual(tri.map(\.nom), ["Anis", "Écorce", "Sauge", "Zeste"])
    }

    // MARK: - ViewModels

    func testLeViewModelDuLexiqueAppliqueLesFiltresEtLeLibelle() throws {
        struct Source: PlantesSource { let liste: [Plante]; func plantes() -> [Plante] { liste } }
        let vm = LexiquePlantesViewModel(source: Source(liste: try plantes()))
        XCTAssertEqual(vm.plantes.count, 3)
        XCTAssertEqual(vm.libelleFiltres, "Filtres")
        XCTAssertEqual(vm.apercu(categories: [.stressSommeil]), 1)
        vm.categories = [.stressSommeil]
        XCTAssertEqual(vm.plantes.map(\.id), ["plante_stress"])
        XCTAssertEqual(vm.libelleFiltres, "Filtres (1)")
    }

    func testLaListeAnnonceLeNombreDePlantes() throws {
        struct F: FichesNaturoSource { let liste: [FicheNaturo]; func fiches() -> [FicheNaturo] { liste } }
        struct P: PlantesSource { let liste: [Plante]; func plantes() -> [Plante] { liste } }
        let vm = BoiteAOutilsViewModel(fiches: F(liste: try fiches()), plantes: P(liste: try plantes()))
        XCTAssertEqual(vm.descriptionLexique, "3 plantes classées : symptômes, dosage et contre-indications.")
        XCTAssertFalse(vm.estVide)
    }

    // MARK: - Donnees de production

    func testLesDonneesDeProductionSontCompletes() {
        let fiches = FichesNaturoRepository(bundle: .main).fiches()
        XCTAssertEqual(fiches.count, 7)
        XCTAssertEqual(Set(fiches.map(\.id)).count, fiches.count, "identifiants uniques")
        XCTAssertEqual(SectionsNaturo.construire(fiches).count, 4)

        let plantes = PlantesRepository(bundle: .main).plantes()
        XCTAssertEqual(plantes.count, 49)
        XCTAssertEqual(Set(plantes.map(\.id)).count, plantes.count, "identifiants uniques")
        XCTAssertTrue(plantes.allSatisfy { !$0.categories.isEmpty }, "chaque plante porte au moins une categorie (sinon elle sort des filtres)")
    }
}
