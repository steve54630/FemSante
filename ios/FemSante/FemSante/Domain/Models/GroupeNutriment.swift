import Foundation

/// Grand groupe de classement des micronutriments (`NutrientGroup`, Android) : sert de puces de
/// filtre. **L'ordre de declaration est l'ordre d'affichage.**
enum GroupeNutriment: String, Decodable, CaseIterable, Identifiable {
    case liposoluble = "LIPOSOLUBLE"
    case hydrosoluble = "HYDROSOLUBLE"
    case mineral = "MINERAL"
    case oligo = "OLIGO"

    var id: String { rawValue }

    var libelle: String {
        switch self {
        case .liposoluble: "Vitamines liposolubles"
        case .hydrosoluble: "Vitamines hydrosolubles"
        case .mineral: "Minéraux majeurs"
        case .oligo: "Oligo-éléments"
        }
    }

    /// Position dans l'ordre d'affichage (equivalent de `ordinal`).
    var ordre: Int { Self.allCases.firstIndex(of: self) ?? Self.allCases.count }
}
