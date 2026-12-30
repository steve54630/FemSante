import Foundation

/// Module d'appartenance d'un contenu (`MediaModule`, Android) : une rubrique de Decouvrir.
enum ModuleMedia: String, Decodable, Identifiable {
    case tete = "TETE"
    case corps = "CORPS"

    var id: String { rawValue }

    /// Libelles de `strings.xml` : option_tete, option_corps.
    var titre: String {
        switch self {
        case .tete: "Bien dans ta tête"
        case .corps: "Bien dans ton corps"
        }
    }
}
