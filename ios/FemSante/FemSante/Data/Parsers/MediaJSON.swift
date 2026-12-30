import Foundation

/// Lecture de `media.json` (`MediaJsonParser`, Android). Une entree incomplete ou de valeur inconnue
/// est **ignoree** plutot que de faire echouer tout le catalogue. Comme sur Android, `premium` et
/// `pdf` absents valent `false`.
enum MediaJSON {
    private struct Entree: Decodable {
        let title: String?
        let type: String?
        let category: String?
        let module: String?
        let premium: Bool?
        let pdf: Bool?

        func contenu() -> ContenuMedia? {
            guard let titre = title, !titre.trimmingCharacters(in: .whitespaces).isEmpty,
                  let type = type.flatMap(TypeMedia.init(rawValue:)),
                  let categorie = category.flatMap(CategorieMedia.init(rawValue:)),
                  let module = module.flatMap(ModuleMedia.init(rawValue:)) else { return nil }
            return ContenuMedia(titre: titre, type: type, categorie: categorie, module: module,
                                estPremium: premium ?? false, aPdf: pdf ?? false)
        }
    }

    static func decoder(_ data: Data) throws -> [ContenuMedia] {
        if data.allSatisfy({ $0 == 0x20 || $0 == 0x0A || $0 == 0x0D || $0 == 0x09 }) { return [] }
        return try JSONDecoder().decode([Entree].self, from: data).compactMap { $0.contenu() }
    }

    /// Ne leve jamais : fichier absent ou illisible = catalogue vide.
    static func decoderOuVide(_ data: Data?) -> [ContenuMedia] {
        guard let data else { return [] }
        return (try? decoder(data)) ?? []
    }
}
