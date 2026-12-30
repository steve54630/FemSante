import Foundation
import Observation

/// Lignes de l'ecran « Ressources » : les fiches PDF, puis les raccourcis vers Micronutriments et
/// FODMAP, dans cet ordre (`RessourceFragment`, Android).
@MainActor @Observable
final class RessourcesViewModel {
    let lignes: [LigneRessource]

    init(source: RessourcesSource) {
        lignes = source.documents().map(LigneRessource.document) + [.micronutriments, .fodmap]
    }
}
