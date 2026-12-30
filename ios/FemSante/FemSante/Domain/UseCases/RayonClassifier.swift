import Foundation

/// Associe un **aliment** (nom d'ingredient) a son rayon (`RayonClassifier`, Android).
///
/// Table definie une seule fois par aliment, generee a partir de la table Android (102 entrees).
/// Tout aliment inconnu retombe sur `.autre`. Reservee a la construction de la liste de courses.
enum RayonClassifier {
    private static let parRayon: [Rayon: [String]] = [
        // FRUITS_LEGUMES
        .fruitsLegumes: [
            "Ail",
            "Avocat",
            "Banane",
            "Blettes",
            "Carottes",
            "Champignons",
            "Citron",
            "Crudités",
            "Épinards",
            "Feuilles de salade",
            "Jus de citron",
            "Melon",
            "Myrtilles",
            "Oignon",
            "Oignon jaune",
            "Panais",
            "Pommes",
            "Pousses d'épinards",
            "Pousses d'épinards (hiver/printemps) ou tomates cerises (été)",
            "Pousses d'épinards / roquette / petits pois / betterave",
        ],
        // BOULANGERIE
        .boulangerie: [
            "Pain sans gluten",
            "Pâte à tarte",
        ],
        // CREMERIE_OEUFS
        .cremerieOeufs: [
            "Beurre",
            "Fromage frais de chèvre ou brebis",
            "Lait",
            "Œuf",
            "Œufs",
            "Tofu",
            "Tofu fumé",
            "Yaourt de cacao",
            "Yaourt végétal",
        ],
        // POISSONNERIE
        .poissonnerie: [
            "Protéine",
            "Saumon fumé",
        ],
        // CONSERVES
        .conserves: [
            "Betterave cuite",
            "Betteraves cuites",
            "Châtaignes cuites",
            "Haricots rouges",
            "Pois chiches",
            "Thon",
        ],
        // EPICERIE_SECHE
        .epicerieSeche: [
            "Amandes et noisettes",
            "Bicarbonate",
            "Bouillon cube de légumes",
            "Cacao",
            "Cacao en poudre",
            "Chocolat noir",
            "Chocolat noir 70 %",
            "Compote de pommes",
            "Compote sans sucre",
            "Dattes Medjool",
            "Farine de blé T110",
            "Farine de maïs",
            "Farine de pois chiches",
            "Farine de riz complet",
            "Farine de sarrasin",
            "Farine sans gluten",
            "Flocons d'avoine",
            "Graines de courge",
            "Graines de lin",
            "Graines de sésame",
            "Lentilles corail",
            "Levure boulangère",
            "Levure chimique",
            "Noix de coco râpée",
            "Pépites de chocolat noir",
            "Poudre à lever",
            "Poudre d'amande",
            "Poudre d'amandes",
            "Psyllium",
            "Semoule de maïs",
            "Sucre complet",
        ],
        // HUILES_CONDIMENTS
        .huilesCondiments: [
            "Beurre de cacahuètes",
            "Huile d'olive",
            "Huile de coco",
            "Huile de colza",
            "Moutarde",
            "Moutarde douce",
            "Purée d'amandes",
            "Sauce chili",
            "Sauce soja",
            "Sauce soja sucrée",
            "Tahini",
            "Vinaigre balsamique",
        ],
        // EPICES
        .epices: [
            "Cannelle",
            "Cumin",
            "Cumin, sel, poivre",
            "Curcuma",
            "Curry",
            "Origan",
            "Paprika",
            "Poivre",
            "Poivre, sel",
            "Sel",
            "Sel, poivre",
            "Sel, poivre, cumin",
            "Thym",
        ],
        // BOISSONS_VEGETALES
        .boissonsVegetales: [
            "Boisson végétale",
            "Crème de coco",
            "Lait de coco",
            "Lait végétal",
            "Lait végétal ou crème végétale",
        ],
        // AUTRE
        .autre: [
            "Eau",
            "Eau tiède",
        ],
    ]

    private static let parNom: [String: Rayon] = {
        var table: [String: Rayon] = [:]
        for (rayon, noms) in parRayon { for nom in noms { table[nom] = rayon } }
        return table
    }()

    /// Rayon de l'aliment, ou `.autre` s'il n'est pas repertorie.
    static func rayon(pour nom: String) -> Rayon { parNom[nom] ?? .autre }
}
