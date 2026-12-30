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

/// Phase du cycle (miroir de `CyclePhase`). Le calcul reel viendra avec l'ecran Calendrier.
enum PhaseCycle: CaseIterable {
    case menstruelle, folliculaire, ovulation, luteale, indeterminee

    /// Libelle utilise dans `recipes.json` (`toRecipePhaseLabel` cote Android) ; `nil` si phase inconnue.
    var libelleRecette: String? {
        switch self {
        case .menstruelle: "Menstruelle"
        case .folliculaire: "Folliculaire"
        case .ovulation: "Ovulatoire"
        case .luteale: "Lutéale"
        case .indeterminee: nil
        }
    }
}

extension Optional where Wrapped == PhaseCycle {
    var libelleRecette: String? { self?.libelleRecette }
}

/// Une recette convient a toutes les phases si elle porte ce libelle (`RECIPE_PHASE_ALL`).
let phaseRecetteToutes = "Toutes"
