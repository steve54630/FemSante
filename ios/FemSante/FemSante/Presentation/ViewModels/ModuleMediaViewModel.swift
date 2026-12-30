import Foundation
import Observation

/// Etat d'un ecran de module (`BienTeteActivity` / `BienCorpsActivity`, Android) : type, theme et cadenas.
@MainActor @Observable
final class ModuleMediaViewModel {
    let module: ModuleMedia
    private let catalogue: [ContenuMedia]
    private let acces: AccesContenuSource

    var type: TypeMedia { didSet { if type != oldValue { categorie = nil } } }
    var categorie: CategorieMedia?

    init(module: ModuleMedia, source: MediaSource, acces: AccesContenuSource) {
        self.module = module
        catalogue = source.contenus(de: module)
        self.acces = acces
        type = FiltreMedia.types(de: catalogue).first ?? .video
    }

    /// Le selecteur Videos / Audios n'apparait que si le module a les deux (Tete oui, Corps non).
    var types: [TypeMedia] { FiltreMedia.types(de: catalogue) }
    var categories: [CategorieMedia] { FiltreMedia.categories(de: catalogue, type: type) }
    var contenus: [ContenuMedia] { FiltreMedia.filtrer(catalogue, type: type, categorie: categorie) }

    func estVerrouille(_ contenu: ContenuMedia) -> Bool { contenu.estPremium && !acces.aAcces }
}
