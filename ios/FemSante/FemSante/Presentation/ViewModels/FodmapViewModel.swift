import Foundation
import Observation

/// Etat du guide FODMAP (`FodmapActivity`, Android) : recherche, statut et aliments depliés.
@MainActor @Observable
final class FodmapViewModel {
    private let tous: [AlimentFodmap]

    var recherche = ""
    var statut: StatutFodmap?
    private(set) var deplies: Set<String> = []
    var infoDepliee = false

    init(source: FodmapSource) { tous = source.tous() }

    var aliments: [AlimentFodmap] { FiltreFodmap.filtrer(tous, recherche: recherche, statut: statut) }

    func estDeplie(_ aliment: AlimentFodmap) -> Bool { deplies.contains(aliment.id) }

    /// Deplie/replie la portion-limite et les remarques de l'aliment touche.
    func basculer(_ aliment: AlimentFodmap) {
        if !deplies.insert(aliment.id).inserted { deplies.remove(aliment.id) }
    }
}
