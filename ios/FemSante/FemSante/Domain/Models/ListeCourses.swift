import Foundation

/// Une recette retenue pour la liste de courses, avec le nombre de fois qu'on veut la realiser
/// (`RecipeSelection`, Android).
struct SelectionRecette: Equatable {
    let recette: Recette
    let nombre: Int
}

/// Un ingredient agrege de la liste de courses (`ShoppingItem`).
struct ArticleCourses: Equatable, Identifiable {
    let nom: String
    /// Quantites agregees, pretes a afficher (`["350 g", "3 poignée"]`). Vide si aucune quantite chiffree.
    let quantites: [String]
    let rayon: Rayon

    var id: String { nom }
}

/// Une section de la liste (un rayon et ses ingredients) (`ShoppingSection`).
struct SectionCourses: Equatable, Identifiable {
    let rayon: Rayon
    let articles: [ArticleCourses]

    var id: Rayon { rayon }
}

/// Une recette de la liste avec son compteur (`ShoppingRecipe`).
struct RecetteChoisie: Equatable, Identifiable {
    let recette: Recette
    let nombre: Int

    var id: String { recette.id }
}

/// Recette retenue telle que conservee entre deux lancements : seulement l'id et le nombre.
struct SelectionStockee: Codable, Equatable {
    let id: String
    var nombre: Int
}
