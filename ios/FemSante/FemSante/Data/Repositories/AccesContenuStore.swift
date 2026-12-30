import Foundation
import Observation

/// Acces premium de l'appli. Il vient du compte (cle API `acces`, fixee par `SessionStore`) ; sans
/// compte, il vaut `false` (contenu gratuit seulement). En DEBUG, une surcharge permet de tester les
/// deux cas avec un meme compte (menu « Demo », ou `-accesPremium oui|non|reel`).
@MainActor @Observable
final class AccesContenuStore: AccesContenuSource {
    enum Surcharge: String, CaseIterable, Identifiable {
        case reel = "Réel", sansAcces = "Sans accès", avecAcces = "Avec accès"
        var id: String { rawValue }
    }

    /// Droit venant du compte connecte.
    var accesCompte: Bool
    #if DEBUG
    var surcharge: Surcharge = .reel
    #endif

    var aAcces: Bool {
        get {
            #if DEBUG
            switch surcharge {
            case .sansAcces: return false
            case .avecAcces: return true
            case .reel: break
            }
            #endif
            return accesCompte
        }
        set { accesCompte = newValue }
    }

    init(aAcces: Bool = false) {
        accesCompte = aAcces
        #if DEBUG
        switch UserDefaults.standard.string(forKey: "accesPremium")?.lowercased() {
        case "oui", "yes", "true": surcharge = .avecAcces
        case "non", "no", "false": surcharge = .sansAcces
        default: break
        }
        #endif
    }
}
