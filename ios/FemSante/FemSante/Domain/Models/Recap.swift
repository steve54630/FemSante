import Foundation

/// « Recap pour mon medecin » (`MedicalReport*`, Android) : les choix de la personne et le document a dessiner.
/// L'agregation et tous les textes viennent de `:shared` (`MedicalReportBuilder`, `MedicalReportFormatter`) :
/// ici, seulement des valeurs Swift pour ne pas exposer Kotlin a l'ecran ni au dessin du PDF.

/// Periode couverte, a partir d'aujourd'hui en arriere (`ReportPeriod`, Android).
enum PeriodeRecap: CaseIterable, Hashable {
    case unMois, troisMois, sixMois

    var mois: Int {
        switch self {
        case .unMois: 1
        case .troisMois: 3
        case .sixMois: 6
        }
    }

    var libelle: String { "\(mois) mois" }
}

/// Niveau de detail (`ReportFormat`, Android).
enum DetailRecap: CaseIterable, Hashable {
    case synthese, journal

    var libelle: String {
        switch self {
        case .synthese: "Synthèse seule"
        case .journal: "Synthèse + journal jour par jour"
        }
    }
}

/// Ce qu'il faut lire en base pour une periode : les journees du journal et les jours de cycle.
struct DonneesRecap: Equatable {
    var journees: [JourneeJournal] = []
    var cycle: [JourCycle] = []
}

/// Le contenu du PDF, pret a dessiner (miroir de `ReportDocument`, `:shared`).
struct DocumentRecap: Equatable {
    struct Champ: Equatable {
        let libelle: String
        let valeur: String
        /// Valeurs chronologiques d'une mesure : une courbe suit des 3 points.
        var courbe: [Double] = []
    }
    struct Section: Equatable {
        let titre: String
        let champs: [Champ]
    }
    struct Jour: Equatable {
        let titre: String
        let details: [String]
    }
    struct Journal: Equatable {
        let titre: String
        let texteVide: String?
        let jours: [Jour]
    }

    let titre: String
    let periode: String
    let genereLe: String
    let sections: [Section]
    let journal: Journal?
    let piedDePage: String
}
