import Foundation
import Observation

/// Etat de la liste de la Boite a outils (`ToolboxActivity`, Android) : fiches par categorie.
@MainActor @Observable
final class BoiteAOutilsViewModel {
    let sections: [SectionNaturo]
    /// Nombre de plantes du lexique, pour la description du lien (« 49 plantes classees… »).
    let nombrePlantes: Int

    init(fiches: FichesNaturoSource, plantes: PlantesSource) {
        sections = SectionsNaturo.construire(fiches.fiches())
        nombrePlantes = plantes.plantes().count
    }

    /// Les fiches sont locales et sans verrou (Android n'en pose pas sur la Boite a outils).
    var estVide: Bool { sections.isEmpty }

    var descriptionLexique: String {
        "\(nombrePlantes) plantes classées : symptômes, dosage et contre-indications."
    }
}

/// Etat du lexique des plantes (`PlantLexiconActivity`, Android) : recherche et categories en attente
/// d'application (feuille du bas).
@MainActor @Observable
final class LexiquePlantesViewModel {
    private let catalogue: [Plante]

    var recherche = ""
    var categories: Set<CategorieSymptome> = []

    init(source: PlantesSource) {
        catalogue = FiltrePlantes.alphabetique(source.plantes())
    }

    var plantes: [Plante] { FiltrePlantes.filtrer(catalogue, categories: categories, recherche: recherche) }
    var categoriesDisponibles: [CategorieSymptome] { FiltrePlantes.categories(de: catalogue) }

    /// Apercu du bouton « Voir les resultats (n) » avant d'appliquer.
    func apercu(categories: Set<CategorieSymptome>) -> Int {
        FiltrePlantes.filtrer(catalogue, categories: categories, recherche: recherche).count
    }

    /// « Filtres » ou « Filtres (2) ».
    var libelleFiltres: String { categories.isEmpty ? "Filtres" : "Filtres (\(categories.count))" }
}
