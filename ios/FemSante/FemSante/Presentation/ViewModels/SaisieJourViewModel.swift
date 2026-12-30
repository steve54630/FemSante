import Foundation
import Observation
import Shared

/// Les quatre onglets de la saisie (`bottom_nav_calendar_add`, Android).
enum OngletSaisie: CaseIterable, Hashable {
    case corps, moral, modeDeVie, mesures

    var titre: String {
        switch self {
        case .corps: "Corps & douleur"
        case .moral: "Moral & sommeil"
        case .modeDeVie: "Mode de vie"
        case .mesures: "Mesures"
        }
    }

    var icone: String {
        switch self {
        case .corps: "figure.arms.open"
        case .moral: "brain.head.profile"
        case .modeDeVie: "figure.walk"
        case .mesures: "ruler"
        }
    }
}

/// Saisie (ou modification) d'une journee du journal (`EntryAddActivity`, Android). Les quatre onglets partagent
/// un seul brouillon : changer d'onglet ne perd rien. Rien n'est ecrit avant « Enregistrer les choix ».
@MainActor @Observable
final class SaisieJourViewModel {
    let jour: JourCalendaire
    /// `nil` : creation ; sinon identifiant de la journee modifiee.
    let id: Int64?
    var brouillon: BrouillonJournee
    var onglet: OngletSaisie = .corps
    var abandonDemande = false
    var erreur: String?
    /// Passe a `true` une fois la journee ecrite : l'ecran se ferme.
    private(set) var enregistre = false

    private let source: SaisieJournalSource?
    /// Android refuse d'enregistrer sans compte (« Erreur d'authentification »).
    private let peutEnregistrer: Bool

    init(jour: JourCalendaire, existante: JourneeJournal?, source: SaisieJournalSource?, peutEnregistrer: Bool) {
        self.jour = jour
        id = existante?.id
        brouillon = existante.map(BrouillonJournee.init) ?? BrouillonJournee()
        self.source = source
        self.peutEnregistrer = peutEnregistrer
        #if DEBUG
        // `-ongletSaisie mesures|modeDeVie|moral` : ouvre cet onglet (captures d'ecran).
        // `-douleurDemo BASSIN:7,TETE:3` : pre-remplit la douleur par zone.
        for paire in (UserDefaults.standard.string(forKey: "douleurDemo") ?? "").split(separator: ",") {
            let p = paire.split(separator: ":")
            if p.count == 2, let zone = PainZone.depuis(nom: String(p[0])), let n = Int(p[1]) { brouillon.definirIntensite(zone: zone, niveau: n) }
        }
        switch UserDefaults.standard.string(forKey: "ongletSaisie") {
        case "corps": onglet = .corps
        case "mesures": onglet = .mesures
        case "modeDeVie": onglet = .modeDeVie
        case "moral": onglet = .moral
        default: break
        }
        #endif
    }

    var titre: String { jour.titreLong }
    var estModification: Bool { id != nil }

    /// Le bouton de retour demande toujours confirmation, comme Android (`discard_entry_*`).
    func demanderAbandon() { abandonDemande = true }

    func enregistrer() {
        guard peutEnregistrer else { erreur = "Erreur d'authentification"; return }
        guard let source else { erreur = "Une erreur est survenue, réessaie dans un instant."; return }
        do {
            try source.enregistrer(brouillon, le: jour, id: id)
            erreur = nil
            enregistre = true
        } catch {
            erreur = "Une erreur est survenue, réessaie dans un instant."
        }
    }
}
