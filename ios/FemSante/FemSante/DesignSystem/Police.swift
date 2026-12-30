import SwiftUI
import CoreText

enum Police {
    /// Grand titre d'ecran (Lato Bold). Android : 40 sp de base.
    static func titre(_ taille: CGFloat = 40) -> Font {
        .custom(Polices.titre, size: taille, relativeTo: .largeTitle)
    }

    /// Texte courant (DIN Pro). `gras` correspond a `textStyle="bold"` cote Android.
    static func texte(_ taille: CGFloat, gras: Bool = false, relativeTo style: Font.TextStyle = .body) -> Font {
        let police = Font.custom(Polices.texte, size: taille, relativeTo: style)
        return gras ? police.bold() : police
    }
}
