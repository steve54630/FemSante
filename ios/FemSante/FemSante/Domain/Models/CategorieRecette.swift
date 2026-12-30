import Foundation

/// Categorie d'une recette. Valeurs JSON identiques a `RecipeCategory` (Android).
enum CategorieRecette: String, Decodable, CaseIterable, Identifiable {
    case breakfast = "BREAKFAST"
    case entree = "ENTREE"
    case plat = "PLAT"
    case dessert = "DESSERT"

    var id: String { rawValue }

    /// Libelle d'une carte et de la fiche (`categoryLabel` cote Android).
    var libelle: String {
        switch self {
        case .breakfast: "Petit-déjeuner"
        case .entree: "Entrée"
        case .plat: "Plat"
        case .dessert: "Dessert"
        }
    }

    /// Libelle (pluriel) de la puce de filtre : `breakfeast`, `entry`, `plats`, `dessert` de `strings.xml`.
    var libelleFiltre: String {
        switch self {
        case .breakfast: "Petit-déjeuner"
        case .entree: "Entrées"
        case .plat: "Plats"
        case .dessert: "Desserts"
        }
    }
}
