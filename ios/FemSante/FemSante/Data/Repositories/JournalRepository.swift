import Foundation

/// Lecture du journal (`daily_entry` et ses tables d'etat). Pour l'instant : la douleur du jour, qui teinte la
/// grille du calendrier.
final class JournalRepository: JournalSource {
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
}
