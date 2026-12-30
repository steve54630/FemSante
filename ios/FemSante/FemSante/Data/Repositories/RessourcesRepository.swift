import Foundation

/// Fournit les fiches PDF de l'ecran « Ressources », lues une seule fois depuis `resources.json`
/// (`ResourceContentRepository`, Android). Les PDF sont copies dans l'appli par une build phase.
final class RessourcesRepository: RessourcesSource {
    /// Instance commune (`@Singleton` cote Android).
    static let partage = RessourcesRepository()

    private let bundle: Bundle
    private var cache: [DocumentRessource]?

    init(bundle: Bundle = .main) { self.bundle = bundle }

    func documents() -> [DocumentRessource] {
        if let cache { return cache }
        let data = bundle.url(forResource: "resources", withExtension: "json").flatMap { try? Data(contentsOf: $0) }
        let charge = RessourcesJSON.decoderOuVide(data)
        cache = charge
        return charge
    }

    func urlPdf(de document: DocumentRessource) -> URL? {
        let nom = document.pdf as NSString
        return bundle.url(forResource: nom.deletingPathExtension, withExtension: nom.pathExtension)
    }
}
