import Foundation

/// Construit la liste de courses a partir des recettes retenues, **chacune avec son nombre**
/// de realisations (`ShoppingListBuilder`, Android) : realiser 2 fois une recette double ses
/// ingredients chiffres.
///
/// - Regroupe par **aliment** (dedoublonnage), puis par **rayon** (ordre du parcours magasin).
/// - Additionne les quantites **de meme unite** (250 g + 100 g = 350 g) et **liste** les unites
///   differentes cote a cote. Le multiplicateur ne s'applique qu'aux quantites chiffrees.
/// - Exclut l'eau (jamais achetee).
///
/// Logique pure et deterministe : testable sans appareil.
enum ListeCoursesBuilder {
    private static let exclus: Set<String> = ["Eau", "Eau tiède"]

    static func construire(_ selections: [SelectionRecette]) -> [SectionCourses] {
        var ordreNoms: [String] = []
        var parNom: [String: [(ingredient: IngredientRecette, nombre: Int)]] = [:]
        for selection in selections {
            for ingredient in selection.recette.ingredients where !exclus.contains(ingredient.nom) {
                if parNom[ingredient.nom] == nil { ordreNoms.append(ingredient.nom) }
                parNom[ingredient.nom, default: []].append((ingredient, selection.nombre))
            }
        }

        let articles = ordreNoms.map { nom in
            ArticleCourses(nom: nom,
                           quantites: resumer(parNom[nom] ?? []),
                           rayon: RayonClassifier.rayon(pour: nom))
        }

        return Dictionary(grouping: articles, by: \.rayon)
            .sorted { $0.key.ordre < $1.key.ordre }
            .map { rayon, liste in
                SectionCourses(rayon: rayon, articles: liste.sorted { $0.nom.lowercased() < $1.nom.lowercased() })
            }
    }

    /// Somme par unite (x le nombre de realisations), ou liste les unites distinctes ; ignore les « qs ».
    private static func resumer(_ occurrences: [(ingredient: IngredientRecette, nombre: Int)]) -> [String] {
        var unites: [String?] = []
        var valeurs: [String?: [Double]] = [:]
        for (ingredient, nombre) in occurrences {
            guard let valeur = lireQuantite(ingredient.quantite) else { continue }
            if valeurs[ingredient.unite] == nil { unites.append(ingredient.unite) }
            valeurs[ingredient.unite, default: []].append(valeur * Double(nombre))
        }
        return unites.map { unite in
            let somme = formater((valeurs[unite] ?? []).reduce(0, +))
            guard let unite, !unite.trimmingCharacters(in: .whitespaces).isEmpty else { return somme }
            return "\(somme) \(unite)"
        }
    }

    private static func lireQuantite(_ quantite: String?) -> Double? {
        guard let quantite else { return nil }
        return Double(quantite.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "."))
    }

    private static func formater(_ valeur: Double) -> String {
        valeur == valeur.rounded() ? String(Int(valeur)) : String(valeur)
    }
}
