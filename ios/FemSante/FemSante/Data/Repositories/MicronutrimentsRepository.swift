import Foundation

/// Fournit les fiches et interactions, lues une seule fois (`MicronutrientContentRepository`, Android).
final class MicronutrimentsRepository: MicronutrimentsSource {
    static let partage = MicronutrimentsRepository()

    private let bundle: Bundle
    private var cacheFiches: [Micronutriment]?
    private var cacheInteractions: [InteractionMedicament]?

    init(bundle: Bundle = .main) { self.bundle = bundle }

    func fiches() -> [Micronutriment] {
        if let cacheFiches { return cacheFiches }
        let charge = MicronutrimentsJSON.fichesOuVide(donnees("micronutrients"))
        cacheFiches = charge
        return charge
    }

    func interactions() -> [InteractionMedicament] {
        if let cacheInteractions { return cacheInteractions }
        let charge = MicronutrimentsJSON.interactionsOuVide(donnees("nutrient_interactions"))
        cacheInteractions = charge
        return charge
    }

    private func donnees(_ nom: String) -> Data? {
        bundle.url(forResource: nom, withExtension: "json").flatMap { try? Data(contentsOf: $0) }
    }
}
