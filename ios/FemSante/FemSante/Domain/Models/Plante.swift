import Foundation

/// Categorie de symptome du lexique (`PlantSymptomCategory`, Android). Tagging manuel valide par la
/// dieteticienne : liste fermee. **L'ordre de declaration est l'ordre d'affichage des puces.**
enum CategorieSymptome: String, CaseIterable, Identifiable {
    case digestionTransit = "DIGESTION_TRANSIT"
    case reglesCycle = "REGLES_CYCLE"
    case circulationRetention = "CIRCULATION_RETENTION"
    case stressSommeil = "STRESS_SOMMEIL"
    case fatigueVitalite = "FATIGUE_VITALITE"
    case foieDetox = "FOIE_DETOX"
    case douleursPelviennes = "DOULEURS_PELVIENNES"
    case douleursMusculaires = "DOULEURS_MUSCULAIRES"
    case immuniteInfections = "IMMUNITE_INFECTIONS"
    case respiratoire = "RESPIRATOIRE"
    case peauMuqueuses = "PEAU_MUQUEUSES"

    var id: Self { self }

    var libelle: String {
        switch self {
        case .digestionTransit: "Digestion & transit"
        case .reglesCycle: "Règles & cycle"
        case .circulationRetention: "Circulation & rétention d'eau"
        case .stressSommeil: "Stress, anxiété & sommeil"
        case .fatigueVitalite: "Fatigue & vitalité"
        case .foieDetox: "Foie & détox"
        case .douleursPelviennes: "Douleurs pelviennes & inflammation"
        case .douleursMusculaires: "Douleurs musculaires & articulaires"
        case .immuniteInfections: "Immunité & infections"
        case .respiratoire: "Respiratoire"
        case .peauMuqueuses: "Peau & muqueuses"
        }
    }

    var ordre: Int { Self.allCases.firstIndex(of: self) ?? 0 }
}

/// Fiche d'une plante du lexique (`Plant`, Android), lue dans `plants.json`.
struct Plante: Identifiable, Hashable {
    let id: String
    let nom: String
    let nomLatin: String?
    let symptomePrincipal: String
    let symptomesCibles: [String]
    let partiesUtilisees: [String]
    let proprietes: [String]
    let formesGaleniques: [String]
    let doseMaxParJour: String?
    let contreIndications: [String]
    let categories: Set<CategorieSymptome>
}
