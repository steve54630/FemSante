import Foundation

/// Filtrage pur du lexique des plantes (`PlantFilter`, Android) : ET entre deux criteres independants.
/// - **categories** : la plante doit porter **toutes** les categories cochees ;
/// - **recherche** : sous-chaine du nom, insensible aux accents et a la casse.
enum FiltrePlantes {
    static func filtrer(_ plantes: [Plante], categories: Set<CategorieSymptome>, recherche: String = "") -> [Plante] {
        let requete = normaliser(recherche)
        return plantes.filter { plante in
            categories.isSubset(of: plante.categories)
                && (requete.isEmpty || normaliser(plante.nom).contains(requete))
        }
    }

    /// Categories reellement presentes, dans l'ordre de declaration.
    static func categories(de plantes: [Plante]) -> [CategorieSymptome] {
        Array(Set(plantes.flatMap(\.categories))).sorted { $0.ordre < $1.ordre }
    }

    /// Lexique alphabetique (insensible aux accents), comme l'ordre du fichier d'Android n'est pas garanti.
    static func alphabetique(_ plantes: [Plante]) -> [Plante] {
        plantes.sorted { normaliser($0.nom) < normaliser($1.nom) }
    }

    private static func normaliser(_ texte: String) -> String {
        texte.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
            .trimmingCharacters(in: .whitespaces)
    }
}
