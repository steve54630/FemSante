import Foundation

/// Un ingredient. `quantite` et `unite` sont optionnels (« un filet », « selon les gouts »).
struct IngredientRecette: Decodable, Hashable {
    let nom: String
    let quantite: String?
    let unite: String?
    let note: String?
    let section: String?

    enum CodingKeys: String, CodingKey {
        case nom = "name", quantite = "quantity", unite = "unit", note, section
    }
}
