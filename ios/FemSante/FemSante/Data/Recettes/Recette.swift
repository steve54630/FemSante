import Foundation

/// Une recette du catalogue (`recipes.json`, meme fichier qu'Android). Miroir de `Recipe.kt`.
struct Recette: Decodable, Identifiable, Hashable {
    let id: String
    let categorie: CategorieRecette
    let titre: String
    let portions: String?
    let minutesPreparation: Int?
    let minutesCuisson: Int?
    let ingredients: [IngredientRecette]
    let etapes: [String]
    let conseilNutrition: String?
    let phases: [String]
    let tags: [String]
    /// Absent du JSON = premium (comme `Recipe.isPremium` cote Android : on ne donne jamais par erreur du contenu payant).
    let estPremium: Bool

    var minutesTotal: Int { (minutesPreparation ?? 0) + (minutesCuisson ?? 0) }

    /// « 22 min · Entrée », ou juste la categorie si aucune duree (`metaLine` cote Android).
    var ligneMeta: String {
        minutesTotal > 0 ? "\(minutesTotal) min · \(categorie.libelle)" : categorie.libelle
    }

    enum CodingKeys: String, CodingKey {
        case id, category, title, servings, prepMinutes, cookMinutes
        case ingredients, steps, nutritionTip, phase, tags, premium
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        categorie = try c.decode(CategorieRecette.self, forKey: .category)
        titre = try c.decode(String.self, forKey: .title)
        portions = try c.decodeIfPresent(String.self, forKey: .servings)
        minutesPreparation = try c.decodeIfPresent(Int.self, forKey: .prepMinutes)
        minutesCuisson = try c.decodeIfPresent(Int.self, forKey: .cookMinutes)
        ingredients = try c.decodeIfPresent([IngredientRecette].self, forKey: .ingredients) ?? []
        etapes = try c.decodeIfPresent([String].self, forKey: .steps) ?? []
        conseilNutrition = try c.decodeIfPresent(String.self, forKey: .nutritionTip)
        phases = try c.decodeIfPresent([String].self, forKey: .phase) ?? []
        tags = try c.decodeIfPresent([String].self, forKey: .tags) ?? []
        estPremium = try c.decodeIfPresent(Bool.self, forKey: .premium) ?? true
    }

    init(id: String, categorie: CategorieRecette, titre: String, portions: String? = nil,
         minutesPreparation: Int? = nil, minutesCuisson: Int? = nil,
         ingredients: [IngredientRecette] = [], etapes: [String] = [], conseilNutrition: String? = nil,
         phases: [String] = [], tags: [String] = [], estPremium: Bool = true) {
        self.id = id; self.categorie = categorie; self.titre = titre; self.portions = portions
        self.minutesPreparation = minutesPreparation; self.minutesCuisson = minutesCuisson
        self.ingredients = ingredients; self.etapes = etapes; self.conseilNutrition = conseilNutrition
        self.phases = phases; self.tags = tags; self.estPremium = estPremium
    }
}
