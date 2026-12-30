import Foundation
import Observation

/// Ecran « Mon evolution » : lecture seule de l'historique local, une mesure a la fois.
@MainActor @Observable
final class EvolutionMesuresViewModel {
    private let source: HistoriqueMesuresSource?
    private(set) var historique: [MesuresDuJour] = []
    var metrique: MetriqueMesure = .poids

    init(source: HistoriqueMesuresSource?) {
        self.source = source
        #if DEBUG
        // `-metriqueEvolution taille` : ouvre cette mesure (captures d'ecran).
        if let nom = UserDefaults.standard.string(forKey: "metriqueEvolution"), let m = MetriqueMesure.allCases.first(where: { String(describing: $0) == nom }) { metrique = m }
        #endif
    }

    func charger() { historique = source?.historiqueMesures() ?? [] }

    var serie: [PointMesure] { EvolutionMesures.serie(metrique, dans: historique) }
    var resume: String { EvolutionMesures.resume(metrique, serie: serie) }
}
