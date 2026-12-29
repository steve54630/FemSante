import Foundation

/// Source du catalogue contenu <-> tags.
protocol CatalogueSource {
    func catalogue() -> CatalogueKotlin
}

/// Charge `content_tags.json` depuis les ressources de l'appli, **une seule fois** (paresseux).
///
/// Equivalent de `ContentTagRepository` (Android, `@Singleton`). Le fichier est le meme que celui
/// d'Android : une build phase le copie depuis `appli/app/src/main/assets/`. Fichier absent ou
/// illisible : catalogue vide, l'ecran affiche son etat vide (le squelette tourne sans donnees).
final class CatalogueTagsRepository: CatalogueSource {
    private let bundle: Bundle
    private var cache: CatalogueKotlin?

    init(bundle: Bundle = .main) {
        self.bundle = bundle
    }

    func catalogue() -> CatalogueKotlin {
        if let cache { return cache }
        let data = bundle.url(forResource: "content_tags", withExtension: "json")
            .flatMap { try? Data(contentsOf: $0) }
        let charge = CatalogueTags.decoderOuVide(data)
        cache = charge
        return charge
    }
}
