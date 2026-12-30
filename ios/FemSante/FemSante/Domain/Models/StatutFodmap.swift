import Foundation

/// Statut FODMAP, « feu tricolore » (`FodmapStatus`, Android). **L'ordre de declaration est l'ordre
/// des puces de filtre.** Le libelle est toujours affiche a cote de la pastille : jamais la couleur seule.
enum StatutFodmap: String, Decodable, CaseIterable, Identifiable {
    case pauvre = "PAUVRE"
    case modere = "MODERE"
    case riche = "RICHE"

    var id: String { rawValue }

    var libelle: String {
        switch self {
        case .pauvre: "Pauvre"
        case .modere: "Modéré"
        case .riche: "Riche"
        }
    }
}
