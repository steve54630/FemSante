import Foundation

/// Categorie d'une fiche de la Boite a outils (`ToolboxCategory`, Android). **L'ordre de declaration
/// est l'ordre d'affichage des sections.** La valeur brute est celle de `toolbox.json`.
enum CategorieNaturo: String, Decodable, CaseIterable, Identifiable {
    case massage = "MASSAGE"
    case thermotherapie = "THERMOTHERAPY"
    case aromatherapie = "AROMATHERAPY"
    case phytotherapie = "PHYTOTHERAPY"

    var id: Self { self }

    var libelle: String {
        switch self {
        case .massage: "Massage"
        case .thermotherapie: "Thermothérapie"
        case .aromatherapie: "Aromathérapie"
        case .phytotherapie: "Phytothérapie"
        }
    }

    /// Pictogramme d'en-tete de section (`ic_toolbox_*`, Android).
    var symbole: String {
        switch self {
        case .massage: "hand.raised.fill"
        case .thermotherapie: "flame.fill"
        case .aromatherapie: "drop.fill"
        case .phytotherapie: "leaf.fill"
        }
    }
}

struct AuteurNaturo: Hashable {
    let nom: String
    let role: String
}

/// Un element d'une fiche : plante, huile ou materiel.
struct ElementNaturo: Hashable {
    let nom: String
    let nomLatin: String?
    let proprietes: [String]
    let contreIndications: [String]

    /// « Menthe poivree (Mentha x piperita) » (`createItemView`, Android).
    var titre: String { nomLatin.map { "\(nom) (\($0))" } ?? nom }
}

/// Un mode d'application : indication, zone, etapes.
struct ProtocoleNaturo: Hashable {
    let indication: String
    let zone: String
    let etapes: [String]
}

/// Fiche de naturopathie (`ToolboxAdvice`, Android) ecrite par une naturopathe, lue dans `toolbox.json`.
struct FicheNaturo: Identifiable, Hashable {
    let id: String
    let titre: String
    let categorie: CategorieNaturo
    let auteur: AuteurNaturo
    let resume: String
    let elements: [ElementNaturo]
    let protocoles: [ProtocoleNaturo]
    let precautions: [String]
}

/// Une section de la liste : une categorie et ses fiches. Le lexique des plantes rejoint la section
/// Phytotherapie, en derniere position (`buildRows`, Android).
struct SectionNaturo: Identifiable, Hashable {
    let categorie: CategorieNaturo
    let fiches: [FicheNaturo]
    let avecLexique: Bool

    var id: CategorieNaturo { categorie }
}
