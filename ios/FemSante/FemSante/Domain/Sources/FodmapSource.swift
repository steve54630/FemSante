import Foundation

protocol FodmapSource {
    /// Tous les aliments, dans l'ordre du JSON.
    func tous() -> [AlimentFodmap]
}
