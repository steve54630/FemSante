import SwiftUI

/// Les quatre onglets, dans l'ordre d'Android (`bottom_nav_menu.xml`).
enum Onglet: String, CaseIterable, Identifiable {
    case pourToi, decouvrir, calendrier, compte
    var id: String { rawValue }

    /// Libelles de `strings.xml` : nav_pour_toi, nav_decouvrir, tab_calendar, account.
    var titre: String {
        switch self {
        case .pourToi: "Pour toi"
        case .decouvrir: "Découvrir"
        case .calendrier: "Calendrier"
        case .compte: "Mon compte"
        }
    }

    /// Equivalents SF Symbols des icones Android (coeur, boussole, calendrier, gestion de compte).
    var icone: String {
        switch self {
        case .pourToi: "heart"
        case .decouvrir: "safari"
        case .calendrier: "calendar"
        case .compte: "person.crop.circle"
        }
    }
}
