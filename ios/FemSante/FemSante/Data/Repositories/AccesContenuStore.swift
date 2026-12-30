import Foundation
import Observation

/// Acces premium de l'appli. Sans compte, il vaut `false` (contenu gratuit seulement) ; le compte
/// (login, abonnement) l'alimentera plus tard. En DEBUG, le menu « Demo » et l'argument
/// `-accesPremium YES` permettent de le fixer pour verifier les ecrans.
@MainActor @Observable
final class AccesContenuStore: AccesContenuSource {
    var aAcces: Bool

    init(aAcces: Bool = false) {
        #if DEBUG
        self.aAcces = aAcces || UserDefaults.standard.bool(forKey: "accesPremium")
        #else
        self.aAcces = aAcces
        #endif
    }
}
