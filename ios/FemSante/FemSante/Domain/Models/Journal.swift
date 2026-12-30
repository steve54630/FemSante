import Foundation
import Shared

// Journal quotidien : le meme modele que les tables Room d'Android (`daily_entry` et ses 5 etats).

// Les enums `DayQuality`, `DifficultyCause`, `PhysicalActivity` et `PainZone` sont ceux de `:shared` (une seule liste pour
// Android et iOS, comme pour le moteur de recommandation) : si Android ajoute une zone, iOS la recoit sans rien ecrire.
// Seul le libelle francais est a ajouter ici, et un test echoue tant qu'il manque.

extension PainZone {
    /// Valeur lue en base (« BASSIN »).
    static func depuis(nom: String) -> PainZone? { entries.first { $0.name == nom } }

    /// `zoneLabel` (CalendarUtils, Android).
    var libelle: String? {
        switch name {
        case "BASSIN": "Bassin"
        case "LOMBAIRES": "Lombaires"
        case "SEINS": "Seins"
        case "TETE": "Tête"
        case "ABDOMEN": "Abdomen"
        case "BRAS": "Bras"
        case "CUISSES": "Cuisses"
        case "HAUT_DOS": "Haut du dos"
        case "JAMBES": "Jambes"
        case "AUTRE": "Autre"
        default: nil
        }
    }
}

extension DayQuality {
    static func depuis(nom: String) -> DayQuality? { entries.first { $0.name == nom } }
}

extension DifficultyCause {
    static func depuis(nom: String) -> DifficultyCause? { entries.first { $0.name == nom } }
}

extension PhysicalActivity {
    static func depuis(nom: String) -> PhysicalActivity? { entries.first { $0.name == nom } }
}

/// `BristolType` : echelle de Bristol. Seuls les types 1-3 (constipation) et 5-7 (diarrhee) ont un libelle.
enum TypeBristol: String, CaseIterable {
    case type1 = "TYPE_1", type2 = "TYPE_2", type3 = "TYPE_3", type4 = "TYPE_4"
    case type5 = "TYPE_5", type6 = "TYPE_6", type7 = "TYPE_7", nonRenseigne = "NON_RENSEIGNE"

    static let constipation: [TypeBristol] = [.type1, .type2, .type3]
    static let diarrhee: [TypeBristol] = [.type5, .type6, .type7]

    /// Types proposes selon le transit (`BristolType.typesFor`, Android) : aucun si ni l'un ni l'autre.
    static func types(constipation: Bool, diarrhee: Bool) -> [TypeBristol] {
        (constipation ? Self.constipation : []) + (diarrhee ? Self.diarrhee : [])
    }

    /// Libelles valides par la dieteticienne (identiques a Android).
    var libelle: String? {
        switch self {
        case .type1: "Petites boules dures et séparées"
        case .type2: "En forme de saucisse, grumeleuse"
        case .type3: "En forme de saucisse, avec des craquelures"
        case .type5: "Morceaux mous aux bords nets"
        case .type6: "Morceaux pâteux, bords irréguliers"
        case .type7: "Liquide, sans morceaux solides"
        case .type4, .nonRenseigne: nil
        }
    }

    /// Position dans l'enum Kotlin + 1 (type 1 a 7).
    var numero: Int { (Self.allCases.firstIndex(of: self) ?? 0) + 1 }
}

struct EtatGeneral: Equatable {
    var estFatiguee = false
    /// 0 a 10.
    var douleur = 0
    /// Heures de coucher et de lever, en minutes depuis minuit.
    var coucherMinutes: Int?
    var leverMinutes: Int?
}

struct EtatPsychologique: Equatable {
    var humeur: DayQuality = .bonne
    var causes: [DifficultyCause] = []
    var autres: String?
    var gratitude: String?
}

struct EtatSymptomes: Equatable {
    /// Ancienne liste de zones, sans intensite (gardee pour les saisies anciennes).
    var zones: [PainZone] = []
    var nausees = false
    var autres: String?
    var constipation = false
    var diarrhee = false
    var bristol: TypeBristol = .nonRenseigne
    /// Intensite (1 a 10) par zone, **dans l'ordre d'ecriture** : a egalite, l'ordre d'affichage en depend.
    var douleurParZone: [(zone: PainZone, niveau: Int)] = []

    static func == (a: EtatSymptomes, b: EtatSymptomes) -> Bool {
        a.zones.map(\.name) == b.zones.map(\.name) && a.nausees == b.nausees && a.autres == b.autres && a.constipation == b.constipation
            && a.diarrhee == b.diarrhee && a.bristol == b.bristol
            && a.douleurParZone.map { [$0.zone.name, String($0.niveau)] } == b.douleurParZone.map { [$0.zone.name, String($0.niveau)] }
    }
}

struct EtatContexte: Equatable {
    var activite: PhysicalActivity? = .repos
    var detailActivite: String?
    var medicamentPris = false
    var medicaments: String?
    var repasMatin: String?
    var repasMidi: String?
    var repasSoir: String?
}

struct MesuresCorporelles: Equatable {
    var poidsKg: Double?
    var tailleCm: Double?
    var hanchesCm: Double?
    var cuissesCm: Double?
    var poitrineCm: Double?
    var brasCm: Double?
}

/// Une journee du journal (`DailyEntryFull`, Android ; ne pas confondre avec `EntreeJournal`, la photo pour le moteur) : chaque etat peut manquer.
struct JourneeJournal: Equatable {
    let id: Int64
    let jour: JourCalendaire
    var general: EtatGeneral?
    var psychologique: EtatPsychologique?
    var symptomes: EtatSymptomes?
    var contexte: EtatContexte?
    var mesures: MesuresCorporelles?
}
