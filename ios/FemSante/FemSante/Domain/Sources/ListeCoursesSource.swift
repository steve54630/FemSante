import Foundation

/// Liste de courses conservee **sur l'appareil** (`ShoppingListStore`, Android) : les recettes
/// retenues avec leur nombre de realisations, et les ingredients deja coches en magasin.
///
/// Les implementations sont observables : l'ecran, le badge de l'onglet et le bouton de la fiche
/// recette se mettent a jour ensemble.
@MainActor
protocol ListeCoursesSource: AnyObject {
    /// Recettes retenues, dans l'ordre d'ajout.
    var selections: [SelectionStockee] { get }
    /// Noms d'ingredients coches (« deja pris »).
    var coches: Set<String> { get }

    /// Ajoute la recette (x1) si elle n'y est pas deja.
    func ajouter(_ id: String)
    /// Fixe le nombre de realisations ; un nombre <= 0 retire la recette.
    func fixerNombre(_ id: String, _ nombre: Int)
    func retirer(_ id: String)
    func fixerCoche(_ nom: String, _ estCoche: Bool)
    /// Vide entierement la liste (recettes et coches).
    func vider()
}

extension ListeCoursesSource {
    func contient(_ id: String) -> Bool { selections.contains { $0.id == id } }
}
