import Foundation

protocol MicronutrimentsSource {
    func fiches() -> [Micronutriment]
    func interactions() -> [InteractionMedicament]
}
