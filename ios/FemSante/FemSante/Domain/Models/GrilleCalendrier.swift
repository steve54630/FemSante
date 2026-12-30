import Foundation

/// Qualite d'une journee d'apres la douleur saisie (`CalendarFragment`, Android) : 7 et plus difficile,
/// 4 a 6 moyenne, moins de 4 bonne. Sans saisie, pas de qualite (case neutre).
enum QualiteJour: Equatable {
    case bonne, moyenne, difficile

    init(douleur: Int) {
        self = douleur >= 7 ? .difficile : douleur >= 4 ? .moyenne : .bonne
    }

    /// Texte lu par VoiceOver (`day_quality_*`).
    var libelle: String {
        switch self {
        case .bonne: "bonne journée"
        case .moyenne: "journée moyenne"
        case .difficile: "journée difficile"
        }
    }
}

/// Un mois civil.
struct MoisCalendaire: Hashable, Comparable {
    let annee: Int
    let mois: Int

    init(annee: Int, mois: Int) {
        // Normalise un mois hors 1...12 (utile pour suivant / precedent).
        let indice = annee * 12 + (mois - 1)
        self.annee = Int((Double(indice) / 12).rounded(.down))
        self.mois = indice - self.annee * 12 + 1
    }

    init(_ jour: JourCalendaire) {
        let c = jour.composants
        self.init(annee: c.annee, mois: c.mois)
    }

    var premierJour: JourCalendaire { JourCalendaire(annee: annee, mois: mois, jour: 1) }
    var nombreDeJours: Int { Int(suivant.premierJour.jourEpoch - premierJour.jourEpoch) }
    var suivant: MoisCalendaire { MoisCalendaire(annee: annee, mois: mois + 1) }
    var precedent: MoisCalendaire { MoisCalendaire(annee: annee, mois: mois - 1) }

    func decaler(de mois: Int) -> MoisCalendaire { MoisCalendaire(annee: annee, mois: self.mois + mois) }

    static let noms = ["janvier", "février", "mars", "avril", "mai", "juin", "juillet",
                               "août", "septembre", "octobre", "novembre", "décembre"]

    /// « Mars 2024 » (`updateMonthTitle`, Android).
    var titre: String { "\(Self.noms[mois - 1].prefix(1).uppercased())\(Self.noms[mois - 1].dropFirst()) \(annee)" }

    static func < (a: MoisCalendaire, b: MoisCalendaire) -> Bool { (a.annee, a.mois) < (b.annee, b.mois) }
}

extension JourCalendaire {
    /// 0 = lundi ... 6 = dimanche. Le jour 0 d'epoch (1er janvier 1970) etait un jeudi.
    var indiceSemaine: Int { Int((jourEpoch + 3) % 7 + 7) % 7 }
}

/// Une case de la grille.
struct CaseCalendrier: Equatable, Identifiable {
    let jour: JourCalendaire
    let dansLeMois: Bool
    /// Seulement pour les jours du mois : une case d'un autre mois reste neutre.
    let qualite: QualiteJour?
    let reglesReelles: Bool
    let reglesPrevues: Bool
    let estAujourdhui: Bool

    var id: Int64 { jour.jourEpoch }
    var numero: Int { jour.composants.jour }

    /// « 12, journée difficile, règles » : sans cela VoiceOver ne lirait que le numero et l'information
    /// portee par la couleur serait perdue.
    var descriptionVocale: String {
        var parties = [String(numero)]
        if let qualite { parties.append(qualite.libelle) }
        if reglesReelles { parties.append("règles") } else if reglesPrevues { parties.append("règles prévues") }
        return parties.joined(separator: ", ")
    }
}

/// Construit les semaines d'un mois (lundi en premier), completees par les jours des mois voisins
/// comme la grille d'Android : la premiere ligne commence toujours le lundi, la derniere se termine le
/// dimanche, et le mois n'occupe que les lignes dont il a besoin (4 a 6).
enum GrilleCalendrier {
    static let joursDeLaSemaine = ["LUN.", "MAR.", "MER.", "JEU.", "VEN.", "SAM.", "DIM."]

    static func semaines(
        mois: MoisCalendaire,
        douleurs: [JourCalendaire: Int],
        reglesReelles: Set<JourCalendaire>,
        reglesPrevues: Set<JourCalendaire>,
        aujourdhui: JourCalendaire
    ) -> [[CaseCalendrier]] {
        let debut = mois.premierJour.ajouter(jours: -mois.premierJour.indiceSemaine)
        let total = mois.premierJour.indiceSemaine + mois.nombreDeJours
        let lignes = (total + 6) / 7

        return (0..<lignes).map { ligne in
            (0..<7).map { colonne in
                let jour = debut.ajouter(jours: ligne * 7 + colonne)
                let dansLeMois = MoisCalendaire(jour) == mois
                let reelles = dansLeMois && reglesReelles.contains(jour)
                return CaseCalendrier(
                    jour: jour,
                    dansLeMois: dansLeMois,
                    qualite: dansLeMois ? douleurs[jour].map(QualiteJour.init(douleur:)) : nil,
                    reglesReelles: reelles,
                    reglesPrevues: dansLeMois && !reelles && reglesPrevues.contains(jour),
                    estAujourdhui: dansLeMois && jour == aujourdhui
                )
            }
        }
    }
}

extension JourCalendaire {
    private static let nomsDesJours = ["lundi", "mardi", "mercredi", "jeudi", "vendredi", "samedi", "dimanche"]

    /// « Mercredi 30 décembre 2026 » (titre du detail d'un jour, `EEEE d MMMM yyyy`, Android).
    var titreLong: String {
        let c = composants
        let nom = Self.nomsDesJours[indiceSemaine]
        return "\(nom.prefix(1).uppercased())\(nom.dropFirst()) \(c.jour) \(MoisCalendaire.noms[c.mois - 1]) \(c.annee)"
    }
}
