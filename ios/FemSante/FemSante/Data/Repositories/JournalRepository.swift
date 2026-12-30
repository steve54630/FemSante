import Foundation
import Shared

/// Lecture du journal (`daily_entry` et ses 5 tables d'etat) : la douleur du jour, qui teinte la grille, et le
/// resume d'une journee. La saisie viendra a l'etape suivante.
final class JournalRepository: JournalSource, EntreesJournalSource {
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
