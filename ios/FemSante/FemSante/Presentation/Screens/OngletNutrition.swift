import Foundation

/// Les trois onglets du module Nutrition, dans l'ordre d'Android (`bottom_nav_alim.xml`).
enum OngletNutrition: String, CaseIterable, Identifiable {
    case recettes, liste, ressources

    var id: Self { self }

    /// Libelles de `strings.xml` : recipe, shopping_list_tab, ressources.
    var titre: String {
        switch self {
        case .recettes: "Recettes"
        case .liste: "Ma liste"
        case .ressources: "Ressources nutrition"
        }
    }

    /// Equivalents SF Symbols des icones Android.
    var icone: String {
        switch self {
        case .recettes: "fork.knife"
        case .liste: "cart"
        case .ressources: "doc.text"
        }
    }
}
