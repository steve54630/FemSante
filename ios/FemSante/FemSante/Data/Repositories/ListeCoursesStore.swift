import Foundation
import Observation

/// Persiste la liste de courses **localement** (`UserDefaults`), comme le DataStore d'Android :
/// seulement des identifiants de recettes et des noms d'ingredients, aucune donnee de sante,
/// rien n'est envoye a un serveur.
@MainActor @Observable
final class ListeCoursesStore: ListeCoursesSource {
    private let defaults: UserDefaults
    private static let cleSelections = "liste_courses.selections_json"
    private static let cleCoches = "liste_courses.coches"

    private(set) var selections: [SelectionStockee]
    private(set) var coches: Set<String>

    init(defaults: UserDefaults = EnvironnementApp.preferences) {
        self.defaults = defaults
        selections = defaults.data(forKey: Self.cleSelections)
            .flatMap { try? JSONDecoder().decode([SelectionStockee].self, from: $0) } ?? []
        coches = Set(defaults.stringArray(forKey: Self.cleCoches) ?? [])
    }

    func ajouter(_ id: String) {
        guard !contient(id) else { return }
        selections.append(SelectionStockee(id: id, nombre: 1))
        sauvegarder()
    }

    func fixerNombre(_ id: String, _ nombre: Int) {
        if nombre <= 0 { retirer(id); return }
        guard let index = selections.firstIndex(where: { $0.id == id }) else { return }
        selections[index].nombre = nombre
        sauvegarder()
    }

    func retirer(_ id: String) {
        selections.removeAll { $0.id == id }
        sauvegarder()
    }

    func fixerCoche(_ nom: String, _ estCoche: Bool) {
        if estCoche { coches.insert(nom) } else { coches.remove(nom) }
        sauvegarder()
    }

    func vider() {
        selections = []
        coches = []
        sauvegarder()
    }

    private func sauvegarder() {
        defaults.set(try? JSONEncoder().encode(selections), forKey: Self.cleSelections)
        defaults.set(Array(coches), forKey: Self.cleCoches)
    }
}
