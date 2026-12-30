import Foundation

/// Apports conseilles selon le profil, en `Micronutriment.unite`. Des textes, volontairement :
/// la donnee n'est pas toujours un nombre simple (« 16 (11 post-menopause) », « 7,5 a 11 »).
struct ApportsNutriment: Decodable, Hashable {
    let femmes: String
    let hommes: String
    let enceintes: String
    let allaitantes: String

    enum CodingKeys: String, CodingKey {
        case femmes = "women", hommes = "men", enceintes = "pregnant", allaitantes = "breastfeeding"
    }
}

/// Une source alimentaire et sa teneur (generalement pour 100 g, sauf mention dans `teneur`).
struct SourceNutriment: Decodable, Hashable {
    let nom: String
    let teneur: String

    enum CodingKeys: String, CodingKey { case nom = "name", teneur = "amount" }
}

/// Fiche d'un micronutriment (`Micronutrient`, Android) : vitamine, mineral ou oligo-element,
/// donnees de `micronutrients.json` validees par la dieteticienne.
struct Micronutriment: Decodable, Identifiable, Hashable {
    let id: String
    let nom: String
    let autreNom: String?
    let groupe: GroupeNutriment
    let unite: String
    let estPremium: Bool
    let apports: ApportsNutriment
    let sources: [SourceNutriment]
    let cofacteurs: String?
    let notes: String?
    /// Phases du cycle pour lesquelles la dieteticienne recommande ce micronutriment.
    let phases: [String]

    enum CodingKeys: String, CodingKey {
        case id, name, otherName, group, unit, premium, intake, sources, cofactors, notes, phase
    }

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(String.self, forKey: .id)
        nom = try c.decode(String.self, forKey: .name)
        autreNom = try c.decodeIfPresent(String.self, forKey: .otherName)
        groupe = try c.decode(GroupeNutriment.self, forKey: .group)
        unite = try c.decode(String.self, forKey: .unit)
        // Premium par defaut, comme le declare `Micronutrient.premium = true` (Android).
        estPremium = try c.decodeIfPresent(Bool.self, forKey: .premium) ?? true
        apports = try c.decode(ApportsNutriment.self, forKey: .intake)
        sources = try c.decodeIfPresent([SourceNutriment].self, forKey: .sources) ?? []
        cofacteurs = try c.decodeIfPresent(String.self, forKey: .cofactors)
        notes = try c.decodeIfPresent(String.self, forKey: .notes)
        phases = try c.decodeIfPresent([String].self, forKey: .phase) ?? []
    }

    init(id: String, nom: String, autreNom: String? = nil, groupe: GroupeNutriment, unite: String,
         estPremium: Bool = true, apports: ApportsNutriment, sources: [SourceNutriment] = [],
         cofacteurs: String? = nil, notes: String? = nil, phases: [String] = []) {
        self.id = id; self.nom = nom; self.autreNom = autreNom; self.groupe = groupe; self.unite = unite
        self.estPremium = estPremium; self.apports = apports; self.sources = sources
        self.cofacteurs = cofacteurs; self.notes = notes; self.phases = phases
    }

    /// « Folates · µg » (`textMeta`, Android).
    var ligneMeta: String { [autreNom, unite].compactMap { $0 }.joined(separator: " · ") }
}

/// Interaction medicament <-> nutriments (`DrugInteraction`, Android) : un medicament (ou une classe)
/// et les nutriments qu'il appauvrit.
struct InteractionMedicament: Decodable, Hashable, Identifiable {
    let medicament: String
    let nutriments: String

    var id: String { medicament }

    enum CodingKeys: String, CodingKey { case medicament = "drug", nutriments = "nutrients" }
}
