import Foundation

/// Filtrage pur du guide FODMAP (`FodmapFilter`, Android) : recherche par nom, insensible aux
/// accents et a la casse, combinee au statut.
enum FiltreFodmap {
    static func filtrer(_ aliments: [AlimentFodmap], recherche: String, statut: StatutFodmap?) -> [AlimentFodmap] {
        let requete = normaliser(recherche)
        return aliments.filter { aliment in
            (statut == nil || aliment.statut == statut)
                && (requete.trimmingCharacters(in: .whitespaces).isEmpty || normaliser(aliment.nom).contains(requete))
        }
    }

    private static func normaliser(_ texte: String) -> String {
        texte.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: nil)
    }
}
