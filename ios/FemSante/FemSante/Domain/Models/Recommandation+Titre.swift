import Foundation
import Observation

extension Recommandation {
    /// Titre lisible tire de l'identifiant, comme `humanizeContentId` (Android) :
    /// retire « .pdf », remplace « _ » par un espace, premiere lettre en majuscule.
    var titre: String {
        var texte = id
        if texte.hasSuffix(".pdf") { texte.removeLast(4) }
        texte = texte.replacingOccurrences(of: "_", with: " ")
        return texte.prefix(1).uppercased() + texte.dropFirst()
    }
}
