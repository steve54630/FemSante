import Foundation

/// Charge `fodmap.json` une seule fois (`FodmapFoodRepository`, Android).
final class FodmapRepository: FodmapSource {
    static let partage = FodmapRepository()

    private let bundle: Bundle
    private var cache: [AlimentFodmap]?

    init(bundle: Bundle = .main) { self.bundle = bundle }

    func tous() -> [AlimentFodmap] {
        if let cache { return cache }
        let data = bundle.url(forResource: "fodmap", withExtension: "json").flatMap { try? Data(contentsOf: $0) }
        let charge = FodmapJSON.decoderOuVide(data)
        cache = charge
        return charge
    }
}
