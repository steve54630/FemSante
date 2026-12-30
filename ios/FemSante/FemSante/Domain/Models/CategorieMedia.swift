import Foundation

/// Theme d'un contenu (`MediaCategory`, Android) : sert de puces de filtre.
/// **L'ordre de declaration est l'ordre d'affichage.**
enum CategorieMedia: String, Decodable, CaseIterable {
    // Module « Bien dans ta tete »
    case artTherapie = "ART_THERAPIE"
    case sophrologie = "SOPHROLOGIE"
    case meditation = "MEDITATION"
    case hypnose = "HYPNOSE"
    case emotions = "EMOTIONS"
    // Module « Bien dans ton corps »
    case yoga = "YOGA"
    case pilates = "PILATES"
    case fitness = "FITNESS"

    var libelle: String {
        switch self {
        case .artTherapie: "Art-thérapie"
        case .sophrologie: "Sophrologie"
        case .meditation: "Méditation"
        case .hypnose: "Hypnose"
        case .emotions: "Émotions"
        case .yoga: "Yoga"
        case .pilates: "Pilates"
        case .fitness: "Fitness"
        }
    }

    var ordre: Int { Self.allCases.firstIndex(of: self) ?? Self.allCases.count }
}
