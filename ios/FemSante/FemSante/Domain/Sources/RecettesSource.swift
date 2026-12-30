import Foundation

protocol RecettesSource {
    func toutes() -> [Recette]
    func recette(id: String) -> Recette?
}
