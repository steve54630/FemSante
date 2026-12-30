import Foundation

/// Source du catalogue contenu <-> tags.
protocol CatalogueSource {
    func catalogue() -> CatalogueKotlin
}
