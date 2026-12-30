import Foundation

/// Charge `recipes.json` une seule fois (equivalent de `RecipeContentRepository`, `@Singleton`).
final class RecettesRepository: RecettesSource {
    /// Instance commune (`@Singleton` cote Android) : le catalogue n'est lu qu'une fois.
    static let partage = RecettesRepository()

    private let bundle: Bundle
    private var cache: [Recette]?

    init(bundle: Bundle = .main) { self.bundle = bundle }

    func toutes() -> [Recette] {
        if let cache { return cache }
        let data = bundle.url(forResource: "recipes", withExtension: "json").flatMap { try? Data(contentsOf: $0) }
        let charge = RecettesJSON.decoderOuVide(data)
        cache = charge
        return charge
    }

    func recette(id: String) -> Recette? { toutes().first { $0.id == id } }
}
