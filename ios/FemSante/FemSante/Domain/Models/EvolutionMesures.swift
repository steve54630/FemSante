import Foundation

/// « Mon evolution » (`MeasureTrendActivity`, Android) : la courbe d'une mesure dans le temps. Pure et testable.

/// Les six mesures (`MeasurementMetric`, Android), dans l'ordre des puces.
enum MetriqueMesure: CaseIterable, Hashable {
    case poids, taille, hanches, cuisses, poitrine, bras

    var libelle: String {
        switch self {
        case .poids: "Poids"
        case .taille: "Taille"
        case .hanches: "Hanches"
        case .cuisses: "Cuisses"
        case .poitrine: "Poitrine"
        case .bras: "Bras"
        }
    }

    var unite: String { self == .poids ? "kg" : "cm" }

    func valeur(dans m: MesuresCorporelles) -> Double? {
        switch self {
        case .poids: m.poidsKg
        case .taille: m.tailleCm
        case .hanches: m.hanchesCm
        case .cuisses: m.cuissesCm
        case .poitrine: m.poitrineCm
        case .bras: m.brasCm
        }
    }
}

/// Les mesures d'une journee, pour l'historique.
struct MesuresDuJour: Equatable {
    let jour: JourCalendaire
    let mesures: MesuresCorporelles
}

struct PointMesure: Equatable {
    let jour: JourCalendaire
    let valeur: Double
    /// « 03/12 » (`dd/MM`).
    var etiquette: String {
        let c = jour.composants
        return String(format: "%02d/%02d", c.jour, c.mois)
    }
}

enum EvolutionMesures {
    static let texteVide = "Aucune mesure enregistrée pour l'instant."

    /// Les jours ou la mesure a ete saisie, du plus ancien au plus recent (les jours sans cette mesure sont ignores).
    static func serie(_ metrique: MetriqueMesure, dans historique: [MesuresDuJour]) -> [PointMesure] {
        historique.compactMap { h in metrique.valeur(dans: h.mesures).map { PointMesure(jour: h.jour, valeur: $0) } }
            .sorted { $0.jour < $1.jour }
    }

    /// « Poids : 62 → 60,5 kg (-1,5 kg) » ; « Poids : 62 kg (1 mesure) » ; sinon le message de vide.
    static func resume(_ metrique: MetriqueMesure, serie: [PointMesure]) -> String {
        guard let premier = serie.first, let dernier = serie.last else { return texteVide }
        let unite = metrique.unite
        if serie.count == 1 { return "\(metrique.libelle) : \(nombre(premier.valeur)) \(unite) (1 mesure)" }
        return "\(metrique.libelle) : \(nombre(premier.valeur)) → \(nombre(dernier.valeur)) \(unite) (\(variation(dernier.valeur - premier.valeur, unite)))"
    }

    /// « +1,5 kg », « -2 cm » ou « stable » (`deltaText`, Android).
    static func variation(_ delta: Double, _ unite: String) -> String {
        if delta == 0 { return "stable" }
        return "\(delta > 0 ? "+" : "-")\(nombre(abs(delta))) \(unite)"
    }

    /// Entier sans decimale, sinon une decimale avec la virgule (`num`, Android : `%.1f`, France).
    static func nombre(_ valeur: Double) -> String {
        valeur.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(valeur)) : String(format: "%.1f", valeur).replacingOccurrences(of: ".", with: ",")
    }
}
