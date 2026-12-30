import Foundation

/// Catalogue `media.json`, lu une seule fois (`MediaContentRepository`, Android), et fiches PDF embarquees.
final class MediaRepository: MediaSource {
    static let partage = MediaRepository()

    private let bundle: Bundle
    private var cache: [ContenuMedia]?

    init(bundle: Bundle = .main) { self.bundle = bundle }

    func contenus(de module: ModuleMedia) -> [ContenuMedia] {
        tous().filter { $0.module == module }
    }

    /// Tous les contenus des deux modules (pour retrouver celui qu'une recommandation designe par son titre).
    func tousLesContenus() -> [ContenuMedia] { tous() }

    /// Fiche PDF d'une video, ou `nil` si le contenu n'en a pas ou si le fichier manque.
    func urlPdf(de contenu: ContenuMedia) -> URL? {
        contenu.aPdf ? bundle.url(forResource: contenu.titre, withExtension: "pdf") : nil
    }

    private func tous() -> [ContenuMedia] {
        if let cache { return cache }
        let data = bundle.url(forResource: "media", withExtension: "json").flatMap { try? Data(contentsOf: $0) }
        let charge = MediaJSON.decoderOuVide(data)
        cache = charge
        return charge
    }
}
