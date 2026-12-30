import Foundation

protocol MediaSource {
    /// Contenus du module, dans l'ordre du catalogue.
    func contenus(de module: ModuleMedia) -> [ContenuMedia]
}
