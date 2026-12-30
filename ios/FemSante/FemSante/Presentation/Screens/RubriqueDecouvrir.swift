import SwiftUI
import os

/// Les quatre rubriques de la bibliotheque, dans l'ordre d'Android (`fragment_explore.xml`).
enum RubriqueDecouvrir: CaseIterable, Identifiable {
    case nutrition, bienDansTaTete, bienDansTonCorps, boiteAOutils

    var id: Self { self }

    /// Libelles de `strings.xml` : option_alim, option_tete, option_corps, option_outils.
    var titre: String {
        switch self {
        case .nutrition: "Nutrition"
        case .bienDansTaTete: "Bien dans ta tête"
        case .bienDansTonCorps: "Bien dans ton corps"
        case .boiteAOutils: "Boîte à outils"
        }
    }
}
