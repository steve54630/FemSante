import SwiftUI

/// Palette « soleil / joie » (charte FemSante). Valeurs reprises de `res/common/values/colors.xml`.
/// Le rose `#C2185B` est reserve aux marqueurs de regles (`roseRegles`).
extension Color {
    /// `yellow_app` : couleur primaire.
    static let jauneApp = Color(hex: 0xF3BC0F)
    /// `yellow_soft` : fond doux des conteneurs primaires.
    static let jauneDoux = Color(hex: 0xFDEFC2)
    /// `orange_app` : libelles de sections et accents.
    static let orangeApp = Color(hex: 0xEE9E3D)
    /// `blue_app` : contour du bandeau incitatif.
    static let bleuApp = Color(hex: 0x0085AC)

    /// `day_medium` : fond des photos de recettes, conseil nutritionnel.
    static let jourMoyen = Color(hex: 0xFFE3A3)
    /// `day_good` et `day_bad` : les autres pastels du calendrier, repris pour les themes et les statuts.
    static let jourBon = Color(hex: 0xC8E6C9)
    static let jourMauvais = Color(hex: 0xF5C2C2)
    /// Marqueurs de regles, et rien d'autre (charte « zero anxiete »).
    static let roseRegles = Color(hex: 0xC2185B)
    /// `calendar_today` : anneau du jour courant.
    static let vertAujourdhui = Color(hex: 0x00897B)
    /// `blue_soft`.
    static let bleuDoux = Color(hex: 0xCDEBF4)
    /// `recipe_text_body` / `recipe_text_note` : texte et notes d'une fiche recette.
    static let texteRecette = Color(hex: 0x333333)
    static let noteRecette = Color(hex: 0x8A8A8A)

    /// Texte de la liste de courses (`onSurface` 0xFF222222) et son gris attenue (`muted` 0xFF9A9A9A).
    static let texteListe = Color(hex: 0x222222)
    static let texteListeAttenue = Color(hex: 0x9A9A9A)

    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}
