import Foundation

/// Lecture de `micronutrients.json` et `nutrient_interactions.json` (`MicronutrientJsonParser`, Android).
/// JSON vide ou blanc = liste vide ; un groupe inconnu refuse toute la liste (une faute de frappe se
/// voit tout de suite, la ou Gson laisserait un groupe nul).
enum MicronutrimentsJSON {
    static func decoderFiches(_ data: Data) throws -> [Micronutriment] {
        try decoder(data)
    }

    static func decoderInteractions(_ data: Data) throws -> [InteractionMedicament] {
        try decoder(data)
    }

    /// Ne leve jamais : fichier absent ou illisible = liste vide (l'ecran reste ouvrable).
    static func fichesOuVide(_ data: Data?) -> [Micronutriment] { (try? data.map(decoderFiches)) ?? [] }
    static func interactionsOuVide(_ data: Data?) -> [InteractionMedicament] { (try? data.map(decoderInteractions)) ?? [] }

    private static func decoder<T: Decodable>(_ data: Data) throws -> [T] {
        if data.allSatisfy({ $0 == 0x20 || $0 == 0x0A || $0 == 0x0D || $0 == 0x09 }) { return [] }
        return try JSONDecoder().decode([T].self, from: data)
    }
}
