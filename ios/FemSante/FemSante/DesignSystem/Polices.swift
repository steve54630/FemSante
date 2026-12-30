import SwiftUI
import CoreText

/// Polices de la charte, reprises d'Android (`res/common/font/`) :
/// - `lato_bold` : **uniquement** les grands titres d'ecran (`AppTextAppearance.TitleFancy`) ;
/// - `dinpro` : tout le reste.
///
/// Les fichiers ne sont pas dupliques dans le depot : une build phase les copie depuis `appli/`,
/// et on les enregistre au lancement (pas de `UIAppFonts` a maintenir). Si une police est absente,
/// SwiftUI retombe sur la police systeme : l'ecran reste lisible.
/// Toutes les tailles suivent Dynamic Type (`relativeTo`), pour l'accessibilite.
enum Polices {
    static let fichiers = ["dinpro", "lato_bold"]

    /// Noms PostScript lus dans les fichiers `.ttf`.
    static let titre = "Lato-Bold"
    static let texte = "DINPro-Medium"

    /// A appeler une fois au lancement.
    static func enregistrer(bundle: Bundle = .main) {
        for fichier in fichiers {
            guard let url = bundle.url(forResource: fichier, withExtension: "ttf") else { continue }
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}
