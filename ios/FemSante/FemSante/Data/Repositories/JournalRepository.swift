import Foundation
import Shared

/// Lecture du journal (`daily_entry` et ses 5 tables d'etat) : la douleur du jour, qui teinte la grille, et le
/// resume d'une journee. La saisie viendra a l'etape suivante.
final class JournalRepository: JournalSource, EntreesJournalSource, SaisieJournalSource, HistoriqueMesuresSource {
    private let base: BaseChiffree
    private let utilisateur: () -> String
    private let calendrier: Calendar

    init(base: BaseChiffree, utilisateur: @escaping () -> String, calendrier: Calendar = .current) {
        self.base = base
        self.utilisateur = utilisateur
        self.calendrier = calendrier
    }

    func douleursParJour() -> [JourCalendaire: Int] {
        // Meme requete qu'Android : une entree sans etat « general » n'a pas de douleur, donc pas de teinte.
        let lignes = (try? base.lignes("""
            SELECT de.date AS date, gs.pain_level AS douleur
            FROM daily_entry de JOIN general_state gs ON de.id = gs.entry_id
            WHERE de.user_id = ?
            """, [.texte(utilisateur())])) ?? []
        var resultat: [JourCalendaire: Int] = [:]
        for ligne in lignes {
            guard let millis = ligne["date"]?.entier, let douleur = ligne["douleur"]?.entier else { continue }
            resultat[JourCalendaire(millisMinuitLocal: millis, calendrier: calendrier)] = Int(douleur)
        }
        return resultat
    }

    // MARK: - Une journee

    func entree(le jour: JourCalendaire) -> JourneeJournal? {
        let millis = jour.millisMinuitLocal(calendrier: calendrier)
        guard let id = try? base.lignes("SELECT id FROM daily_entry WHERE user_id = ? AND date = ? LIMIT 1",
                                        [.texte(utilisateur()), .entier(millis)]).first?["id"]?.entier else { return nil }
        func etat(_ table: String) -> LigneSQL? {
            (try? base.lignes("SELECT * FROM \(table) WHERE entry_id = ? LIMIT 1", [.entier(id)]))?.first
        }
        return JourneeJournal(
            id: id, jour: jour,
            general: etat("general_state").map(Self.general),
            psychologique: etat("psychological_state").map(Self.psychologique),
            symptomes: etat("symptom_state").map(Self.symptomes),
            contexte: etat("context_state").map(Self.contexte),
            mesures: etat("body_measurement").map(Self.mesures)
        )
    }

    func supprimerEntree(id: Int64) throws {
        try base.modifier("DELETE FROM daily_entry WHERE user_id = ? AND id = ?", [.texte(utilisateur()), .entier(id)])
    }

    // MARK: - Recap medical

    /// Les journees completes entre deux jours (bornes incluses), de la plus ancienne a la plus recente.
    func journees(du debut: JourCalendaire, au fin: JourCalendaire) -> [JourneeJournal] {
        let lignes = (try? base.lignes("SELECT date FROM daily_entry WHERE user_id = ? AND date BETWEEN ? AND ? ORDER BY date ASC",
                                       [.texte(utilisateur()), .entier(debut.millisMinuitLocal(calendrier: calendrier)),
                                        .entier(fin.millisMinuitLocal(calendrier: calendrier))])) ?? []
        return lignes.compactMap { $0["date"]?.entier }
            .compactMap { entree(le: JourCalendaire(millisMinuitLocal: $0, calendrier: calendrier)) }
    }

    // MARK: - Historique des mesures

    func historiqueMesures() -> [MesuresDuJour] {
        let lignes = (try? base.lignes("""
            SELECT de.date AS date, bm.weight AS poids, bm.waist AS taille, bm.hips AS hanches,
                   bm.thighs AS cuisses, bm.chest AS poitrine, bm.arms AS bras
            FROM body_measurement bm JOIN daily_entry de ON de.id = bm.entry_id
            WHERE de.user_id = ? ORDER BY de.date ASC
            """, [.texte(utilisateur())])) ?? []
        return lignes.compactMap { l in
            guard let millis = l["date"]?.entier else { return nil }
            func reel(_ cle: String) -> Double? { l[cle]?.reel }
            return MesuresDuJour(jour: JourCalendaire(millisMinuitLocal: millis, calendrier: calendrier),
                                 mesures: MesuresCorporelles(poidsKg: reel("poids"), tailleCm: reel("taille"), hanchesCm: reel("hanches"),
                                                             cuissesCm: reel("cuisses"), poitrineCm: reel("poitrine"), brasCm: reel("bras")))
        }
    }

    // MARK: - Ecriture

    @discardableResult
    func enregistrer(_ brouillon: BrouillonJournee, le jour: JourCalendaire, id: Int64?) throws -> Int64 {
        let utilisatrice = utilisateur()
        return try base.transaction {
            let identifiant: Int64
            if let id {
                // Modification : la journee doit exister et etre a elle (Android ignore le cas en silence, ici c'est une erreur).
                guard try !base.lignes("SELECT id FROM daily_entry WHERE user_id = ? AND id = ?", [.texte(utilisatrice), .entier(id)]).isEmpty else {
                    throw ErreurBase.requete("journée introuvable")
                }
                identifiant = id
            } else {
                // Creation : une journee deja saisie ce jour-la est remplacee avec ses etats (REPLACE, Android).
                let millis = jour.millisMinuitLocal(calendrier: calendrier)
                try base.modifier("DELETE FROM daily_entry WHERE user_id = ? AND date = ?", [.texte(utilisatrice), .entier(millis)])
                try base.modifier("INSERT INTO daily_entry (user_id, date) VALUES (?, ?)", [.texte(utilisatrice), .entier(millis)])
                identifiant = base.derniereLigneInseree
            }
            try ecrireEtats(brouillon, entree: identifiant)
            return identifiant
        }
    }

    /// Les cinq etats sont **toujours** ecrits, meme ceux qu'on n'a pas touches (comme Android) : l'index unique sur
    /// `entry_id` fait que `INSERT OR REPLACE` ecrase la ligne existante.
    private func ecrireEtats(_ b: BrouillonJournee, entree id: Int64) throws {
        func texte(_ valeur: String?) -> ValeurSQL { valeur.map(ValeurSQL.texte) ?? .nul }
        func entier(_ valeur: Int?) -> ValeurSQL { valeur.map { .entier(Int64($0)) } ?? .nul }
        func reel(_ valeur: Double?) -> ValeurSQL { valeur.map(ValeurSQL.reel) ?? .nul }
        let e = ValeurSQL.entier(id)

        try base.modifier("INSERT OR REPLACE INTO general_state (entry_id, is_tired, pain_level, bed_time, wake_time) VALUES (?, ?, ?, ?, ?)",
                          [e, ValeurSQL(b.general.estFatiguee), .entier(Int64(b.general.douleur)), entier(b.general.coucherMinutes), entier(b.general.leverMinutes)])
        try base.modifier("""
            INSERT OR REPLACE INTO psychological_state (day_quality, entry_id, causes, autres, is_emotionally_difficult_day, gratitude)
            VALUES (?, ?, ?, ?, 0, ?)
            """, [.texte(b.psychologique.humeur.name), e, .texte(b.psychologique.causes.map(\.name).joined(separator: ",")),
                  texte(b.psychologique.autres), texte(b.psychologique.gratitude)])
        try base.modifier("""
            INSERT OR REPLACE INTO symptom_state (entry_id, pain_zone, nausea, others, has_constipation, has_diarrhea, bristol_type, pain_by_zone)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """, [e, .texte(b.symptomes.zones.map(\.name).joined(separator: ",")), ValeurSQL(b.symptomes.nausees), texte(b.symptomes.autres),
                  ValeurSQL(b.symptomes.constipation), ValeurSQL(b.symptomes.diarrhee), .texte(b.symptomes.bristol.rawValue),
                  .texte(b.symptomes.douleurParZone.map { "\($0.zone.name):\($0.niveau)" }.joined(separator: ","))])
        try base.modifier("""
            INSERT OR REPLACE INTO context_state (entry_id, physical_activity, activity_detail, medecine_taken, medication_list, diet_morning, diet_noon, diet_evening)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """, [e, texte(b.contexte.activite?.name), texte(b.contexte.detailActivite), ValeurSQL(b.contexte.medicamentPris),
                  texte(b.contexte.medicaments), texte(b.contexte.repasMatin), texte(b.contexte.repasMidi), texte(b.contexte.repasSoir)])
        try base.modifier("INSERT OR REPLACE INTO body_measurement (entry_id, weight, waist, hips, thighs, chest, arms) VALUES (?, ?, ?, ?, ?, ?, ?)",
                          [e, reel(b.mesures.poidsKg), reel(b.mesures.tailleCm), reel(b.mesures.hanchesCm), reel(b.mesures.cuissesCm),
                           reel(b.mesures.poitrineCm), reel(b.mesures.brasCm)])
    }

    // MARK: - Lignes SQL -> modeles. Lecture tolerante : une valeur inconnue (enum renomme) est ignoree, sans planter.

    private static func general(_ l: LigneSQL) -> EtatGeneral {
        EtatGeneral(estFatiguee: l["is_tired"]?.entier == 1, douleur: Int(l["pain_level"]?.entier ?? 0),
                    coucherMinutes: l["bed_time"]?.entier.map(Int.init), leverMinutes: l["wake_time"]?.entier.map(Int.init))
    }

    private static func psychologique(_ l: LigneSQL) -> EtatPsychologique {
        EtatPsychologique(humeur: l["day_quality"]?.texte.flatMap(DayQuality.depuis(nom:)) ?? .bonne,
                          causes: liste(l["causes"]?.texte).compactMap(DifficultyCause.depuis(nom:)),
                          autres: l["autres"]?.texte, gratitude: l["gratitude"]?.texte)
    }

    private static func symptomes(_ l: LigneSQL) -> EtatSymptomes {
        EtatSymptomes(zones: liste(l["pain_zone"]?.texte).compactMap(PainZone.depuis(nom:)),
                      nausees: l["nausea"]?.entier == 1, autres: l["others"]?.texte,
                      constipation: l["has_constipation"]?.entier == 1, diarrhee: l["has_diarrhea"]?.entier == 1,
                      bristol: l["bristol_type"]?.texte.flatMap(TypeBristol.init(rawValue:)) ?? .nonRenseigne,
                      douleurParZone: douleurParZone(l["pain_by_zone"]?.texte))
    }

    private static func contexte(_ l: LigneSQL) -> EtatContexte {
        EtatContexte(activite: l["physical_activity"]?.texte.flatMap(PhysicalActivity.depuis(nom:)),
                     detailActivite: l["activity_detail"]?.texte, medicamentPris: l["medecine_taken"]?.entier == 1,
                     medicaments: l["medication_list"]?.texte, repasMatin: l["diet_morning"]?.texte,
                     repasMidi: l["diet_noon"]?.texte, repasSoir: l["diet_evening"]?.texte)
    }

    private static func mesures(_ l: LigneSQL) -> MesuresCorporelles {
        MesuresCorporelles(poidsKg: l["weight"]?.reel, tailleCm: l["waist"]?.reel, hanchesCm: l["hips"]?.reel,
                           cuissesCm: l["thighs"]?.reel, poitrineCm: l["chest"]?.reel, brasCm: l["arms"]?.reel)
    }

    /// « STRESS,TRISTESSE » (`CausesConverters`, `PainZoneConverter`).
    private static func liste(_ texte: String?) -> [String] {
        guard let texte, !texte.isEmpty else { return [] }
        return texte.split(separator: ",").map(String.init)
    }

    /// « BASSIN:7,TETE:3 » (`PainZoneLevelConverter`) : entrees mal formees, zones inconnues et niveaux hors 1...10 ignores.
    static func douleurParZone(_ texte: String?) -> [(zone: PainZone, niveau: Int)] {
        liste(texte).compactMap { morceau in
            let p = morceau.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
            guard p.count == 2, let zone = PainZone.depuis(nom: p[0]), let niveau = Int(p[1]), (1...10).contains(niveau) else { return nil }
            return (zone, niveau)
        }
    }
}
