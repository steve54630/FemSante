import Foundation

/// Lecture de `resources.json` (`ResourceDocumentJsonParser`, Android).
///
/// Les entrees incompletes (sans `pdf` ou sans `title`) sont **ignorees** plutot que de faire planter
/// l'ecran ; sans `id`, il se deduit du nom du PDF (sans extension).
enum RessourcesJSON {
    private struct Entree: Decodable {
        let id: String?
        let pdf: String?
        let title: String?

        func document() -> DocumentRessource? {
            guard let pdf = pdf?.trimmingCharacters(in: .whitespaces), !pdf.isEmpty,
                  let titre = title?.trimmingCharacters(in: .whitespaces), !titre.isEmpty else { return nil }
            let identifiant = id.flatMap { $0.trimmingCharacters(in: .whitespaces).isEmpty ? nil : $0 }
                ?? (pdf as NSString).deletingPathExtension
            return DocumentRessource(id: identifiant, pdf: pdf, titre: titre)
        }
    }

    static func decoder(_ data: Data) throws -> [DocumentRessource] {
        if data.allSatisfy({ $0 == 0x20 || $0 == 0x0A || $0 == 0x0D || $0 == 0x09 }) { return [] }
        return try JSONDecoder().decode([Entree].self, from: data).compactMap { $0.document() }
    }

    /// Ne leve jamais : fichier absent ou illisible = aucune fiche (l'ecran reste ouvrable).
    static func decoderOuVide(_ data: Data?) -> [DocumentRessource] {
        guard let data else { return [] }
        return (try? decoder(data)) ?? []
    }
}
