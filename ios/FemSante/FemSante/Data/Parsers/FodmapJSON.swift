import Foundation

/// Lecture de `fodmap.json` (`FodmapFoodJsonParser`, Android). Les entrees incompletes ou de
/// categorie/statut inconnus sont **ignorees** plutot que de faire planter l'ecran.
enum FodmapJSON {
    private struct Entree: Decodable {
        let id: String?
        let name: String?
        let category: String?
        let status: String?
        let portion: String?
        let notes: String?

        func aliment() -> AlimentFodmap? {
            guard let id = id.flatMap(nonVide), let nom = name.flatMap(nonVide),
                  let categorie = category.flatMap(CategorieFodmap.init(rawValue:)),
                  let statut = status.flatMap(StatutFodmap.init(rawValue:)) else { return nil }
            return AlimentFodmap(id: id, nom: nom, categorie: categorie, statut: statut,
                                 portion: portion.flatMap(nonVide) ?? "", remarques: notes.flatMap(nonVide) ?? "")
        }

        private func nonVide(_ texte: String) -> String? {
            texte.trimmingCharacters(in: .whitespaces).isEmpty ? nil : texte
        }
    }

    static func decoder(_ data: Data) throws -> [AlimentFodmap] {
        if data.allSatisfy({ $0 == 0x20 || $0 == 0x0A || $0 == 0x0D || $0 == 0x09 }) { return [] }
        return try JSONDecoder().decode([Entree].self, from: data).compactMap { $0.aliment() }
    }

    /// Ne leve jamais : fichier absent ou illisible = guide vide (l'ecran reste ouvrable).
    static func decoderOuVide(_ data: Data?) -> [AlimentFodmap] {
        guard let data else { return [] }
        return (try? decoder(data)) ?? []
    }
}
