#if DEBUG
import Foundation

/// Donnees de demonstration en memoire pour verifier la grille a l'ecran (DEBUG, `-calendrierDemo YES`).
/// Un cycle regulier de 28 jours : les regles du mois precedent et de ce mois, et des journees saisies.
final class CalendrierDemo: CycleSource, JournalSource {
    private var jours: [JourCalendaire: JourCycle] = [:]
    private let douleurs: [JourCalendaire: Int]

    init(aujourdhui: JourCalendaire = .aujourdhui()) {
        let debut = aujourdhui.ajouter(jours: -30)
        for decalage in [0, 1, 2, 3, 4] { // regles passees
            let jour = debut.ajouter(jours: decalage)
            jours[jour] = JourCycle(jour: jour, estRegles: true)
        }
        var d: [JourCalendaire: Int] = [:]
        for (decalage, douleur) in [(-14, 2), (-13, 5), (-12, 8), (-10, 3), (-5, 6), (-3, 9), (-1, 1)] {
            d[aujourdhui.ajouter(jours: decalage)] = douleur
        }
        douleurs = d
    }

    func joursRegles() -> Set<JourCalendaire> { Set(jours.values.filter(\.estRegles).map(\.jour)) }
    func joursSaisis() -> Set<JourCalendaire> { Set(jours.keys) }
    func jour(_ jour: JourCalendaire) -> JourCycle? { jours[jour] }
    func enregistrer(_ jour: JourCycle) throws { jours[jour.jour] = jour }
    func supprimer(_ jour: JourCalendaire) throws { jours[jour] = nil }
    func douleursParJour() -> [JourCalendaire: Int] { douleurs }
}
#endif
