import Foundation

/// Lecture de `recipes.json`. Equivalent de `RecipeJsonParser` (Android).
///
/// Regles reprises d'Android (Gson) : JSON vide ou blanc = catalogue vide ; champs optionnels
/// absents = valeurs par defaut ; `premium` absent = premium. Difference assumee : Gson laisserait
/// passer une recette a categorie inconnue (puis planterait a l'affichage) ; ici **toute la liste
/// est refusee** pour qu'une faute de frappe dans le JSON se voie tout de suite.
enum RecettesJSON {
    static func decoder(_ data: Data) throws -> [Recette] {
        if data.allSatisfy({ $0 == 0x20 || $0 == 0x0A || $0 == 0x0D || $0 == 0x09 }) { return [] }
        return try JSONDecoder().decode([Recette].self, from: data)
    }

    /// Ne leve jamais : fichier absent ou illisible = catalogue vide (le squelette tourne sans donnees).
    static func decoderOuVide(_ data: Data?) -> [Recette] {
        guard let data else { return [] }
        return (try? decoder(data)) ?? []
    }
}
