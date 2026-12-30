import Foundation
import Observation

/// Ecran « Mes preferences » : profil de cycle et durees (`PreferencesActivity`, Android).
/// Enregistrer rend le profil « renseigne » : c'est ce qui active la phase estimee et les previsions.
@MainActor @Observable
final class ReglagesCycleViewModel {
    private let source: ReglagesCycleSource

    var profil: ProfilCycle
    var longueurCycle: Int
    var longueurRegles: Int
    /// Vrai apres un enregistrement : l'ecran affiche « Preferences enregistrees » puis se ferme.
    private(set) var enregistre = false

    init(source: ReglagesCycleSource) {
        self.source = source
        let actuels = source.reglages().borne()
        profil = actuels.profil
        longueurCycle = actuels.longueurCycle
        longueurRegles = actuels.longueurRegles
    }

    /// Les durees ne servent que pour un cycle regulier ou irregulier : sans cycle (pilule), elles n'ont pas de sens.
    /// Android les affiche toujours ; on garde ce comportement et on ne masque rien.
    func enregistrer() {
        source.enregistrer(ReglagesCycle(profil: profil, longueurCycle: longueurCycle, longueurRegles: longueurRegles, estRenseigne: true).borne())
        enregistre = true
    }
}
