import SwiftUI

/// Palette « soleil / joie » (charte FemSante). Valeurs reprises de `res/common/values/colors.xml`.
/// Le rose `#C2185B` est reserve aux marqueurs de regles : il n'apparait pas ici.
extension Color {
    /// `yellow_app` : couleur primaire.
    static let jauneApp = Color(hex: 0xF3BC0F)
    /// `yellow_soft` : fond doux des conteneurs primaires.
    static let jauneDoux = Color(hex: 0xFDEFC2)
    /// `orange_app` : libelles de sections et accents.
    static let orangeApp = Color(hex: 0xEE9E3D)
    /// `blue_app` : contour du bandeau incitatif.
    static let bleuApp = Color(hex: 0x0085AC)

    init(hex: UInt32) {
        self.init(
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255
        )
    }
}

/// Espacements (`res/common/values/dimens.xml` : space_xs/s/m/l, card_corner).
enum Espacement {
    static let xs: CGFloat = 4
    static let s: CGFloat = 8
    static let m: CGFloat = 12
    static let l: CGFloat = 16
    static let rayonCarte: CGFloat = 14
}
