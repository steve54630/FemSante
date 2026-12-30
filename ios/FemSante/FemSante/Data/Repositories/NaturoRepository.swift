import Foundation

/// Fiches de la Boite a outils, lues une seule fois (`ToolboxFileRepository`, Android).
final class FichesNaturoRepository: FichesNaturoSource {
    static let partage = FichesNaturoRepository()

    private let bundle: Bundle
    private var cache: [FicheNaturo]?

    init(bundle: Bundle = .main) { self.bundle = bundle }

    func fiches() -> [FicheNaturo] {
        if let cache { return cache }
        let charge = NaturoJSON.fiches(bundle.url(forResource: "toolbox", withExtension: "json").flatMap { try? Data(contentsOf: $0) })
        cache = charge
        return charge
    }
}

/// Lexique des plantes, lu une seule fois (`PlantContentRepository`, Android).
final class PlantesRepository: PlantesSource {
    static let partage = PlantesRepository()

    private let bundle: Bundle
    private var cache: [Plante]?

    init(bundle: Bundle = .main) { self.bundle = bundle }

    func plantes() -> [Plante] {
        if let cache { return cache }
        let charge = NaturoJSON.plantes(bundle.url(forResource: "plants", withExtension: "json").flatMap { try? Data(contentsOf: $0) })
        cache = charge
        return charge
    }
}
