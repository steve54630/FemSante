import Foundation
import Observation

/// Etat de l'ecran « Ma liste de courses » (`ShoppingListViewModel`, Android) : combine les recettes
/// retenues (avec leur nombre) et les ingredients coches, puis reconstruit la liste groupee par rayon.
@MainActor @Observable
final class ListeCoursesViewModel {
    private let liste: ListeCoursesSource
    private let recettes: RecettesSource

    init(liste: ListeCoursesSource, recettes: RecettesSource) {
        self.liste = liste
        self.recettes = recettes
        nettoyerSelectionsFantomes()
    }

    var recettesChoisies: [RecetteChoisie] {
        liste.selections.compactMap { stockee in
            recettes.recette(id: stockee.id).map { RecetteChoisie(recette: $0, nombre: stockee.nombre) }
        }
    }

    var sections: [SectionCourses] {
        ListeCoursesBuilder.construire(recettesChoisies.map { SelectionRecette(recette: $0.recette, nombre: $0.nombre) })
    }

    var estVide: Bool { recettesChoisies.isEmpty }

    /// Uniquement les ingredients presents aujourd'hui : un nom coche pour une recette depuis retiree
    /// ne doit pas apparaitre « deja pris » si une autre recette reutilise ce nom plus tard.
    var coches: Set<String> { liste.coches.intersection(sections.flatMap(\.articles).map(\.nom)) }

    var nombreArticles: Int { sections.reduce(0) { $0 + $1.articles.count } }
    var nombrePris: Int { coches.count }

    var libelleNombreRecettes: String { "\(recettesChoisies.count) recette(s)" }
    var libelleProgression: String { "\(nombrePris) / \(nombreArticles) pris" }

    func incrementer(_ choisie: RecetteChoisie) { liste.fixerNombre(choisie.id, choisie.nombre + 1) }
    func decrementer(_ choisie: RecetteChoisie) { liste.fixerNombre(choisie.id, choisie.nombre - 1) }
    func basculer(_ article: ArticleCourses) { liste.fixerCoche(article.nom, !coches.contains(article.nom)) }
    func vider() { liste.vider() }

    /// Une recette retiree du catalogue depuis son ajout resterait sinon indefiniment dans la liste.
    private func nettoyerSelectionsFantomes() {
        for stockee in liste.selections where recettes.recette(id: stockee.id) == nil {
            liste.retirer(stockee.id)
        }
    }
}
