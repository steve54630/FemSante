import Foundation
import Security

/// Jours de cycle, dans la table `cycle_day` (`CycleDayDao` / `CycleRepository`, Android).
/// Une seule ligne par jour et par utilisatrice (index unique `user_id` + `date`) : l'ecriture remplace.
final class CycleRepository: CycleSource {
    private let base: BaseChiffree
    private let utilisateur: () -> String
    private let calendrier: Calendar

    /// - Parameter utilisateur: identifiant de l'utilisatrice (colonne `user_id`), lu a chaque appel
    ///   pour suivre un changement de compte.
    init(base: BaseChiffree, utilisateur: @escaping () -> String, calendrier: Calendar = .current) {
        self.base = base
        self.utilisateur = utilisateur
        self.calendrier = calendrier
    }

    func joursRegles() -> Set<JourCalendaire> {
        dates("SELECT date FROM cycle_day WHERE user_id = ? AND is_period = 1")
    }

    func joursSaisis() -> Set<JourCalendaire> {
        dates("SELECT date FROM cycle_day WHERE user_id = ?")
    }

    func jour(_ jour: JourCalendaire) -> JourCycle? {
        let lignes = try? base.lignes("SELECT * FROM cycle_day WHERE user_id = ? AND date = ? LIMIT 1",
                                      [.texte(utilisateur()), .entier(jour.millisMinuitLocal(calendrier: calendrier))])
        guard let ligne = lignes?.first else { return nil }
        return JourCycle(jour: jour,
                         estRegles: ligne["is_period"]?.entier == 1,
                         flux: ligne["flow"]?.texte.flatMap(NiveauFlux.init(rawValue:)),
                         spotting: ligne["spotting"]?.entier == 1)
    }

    func enregistrer(_ jour: JourCycle) throws {
        try base.modifier("""
            INSERT INTO cycle_day (user_id, date, is_period, flow, spotting) VALUES (?, ?, ?, ?, ?)
            ON CONFLICT(user_id, date) DO UPDATE SET is_period = excluded.is_period, flow = excluded.flow, spotting = excluded.spotting
            """,
            [.texte(utilisateur()), .entier(jour.jour.millisMinuitLocal(calendrier: calendrier)),
             ValeurSQL(jour.estRegles), ValeurSQL(jour.flux?.rawValue), ValeurSQL(jour.spotting)])
    }

    func supprimer(_ jour: JourCalendaire) throws {
        try base.modifier("DELETE FROM cycle_day WHERE user_id = ? AND date = ?",
                          [.texte(utilisateur()), .entier(jour.millisMinuitLocal(calendrier: calendrier))])
    }

    /// Les jours de cycle entre deux jours (bornes incluses), du plus ancien au plus recent.
    func joursCycle(du debut: JourCalendaire, au fin: JourCalendaire) -> [JourCycle] {
        let lignes = (try? base.lignes("SELECT date, is_period, flow, spotting FROM cycle_day WHERE user_id = ? AND date BETWEEN ? AND ? ORDER BY date ASC",
                                       [.texte(utilisateur()), .entier(debut.millisMinuitLocal(calendrier: calendrier)),
                                        .entier(fin.millisMinuitLocal(calendrier: calendrier))])) ?? []
        return lignes.compactMap { l in
            guard let millis = l["date"]?.entier else { return nil }
            return JourCycle(jour: JourCalendaire(millisMinuitLocal: millis, calendrier: calendrier),
                             estRegles: l["is_period"]?.entier == 1,
                             flux: l["flow"]?.texte.flatMap(NiveauFlux.init(rawValue:)),
                             spotting: l["spotting"]?.entier == 1)
        }
    }

    private func dates(_ sql: String) -> Set<JourCalendaire> {
        let lignes = (try? base.lignes(sql, [.texte(utilisateur())])) ?? []
        return Set(lignes.compactMap { $0["date"]?.entier }.map { JourCalendaire(millisMinuitLocal: $0, calendrier: calendrier) })
    }
}

/// Reglages du suivi de cycle (profil, durees) et drapeau de l'invitation : dans le Trousseau, chiffres par le
/// systeme, comme `EncryptedSharedPreferences` cote Android. Jamais dans `UserDefaults` (donnee de sante).
struct TrousseauReglagesCycle: ReglagesCycleSource, InvitationCycleSource {
    let service: String
    private let compteReglages = "reglages"
    private let compteInvitation = "invitation-vue"

    /// `service` ne change qu'en test, pour ne pas toucher aux vrais reglages.
    init(service: String = EnvironnementApp.nomIsole("fr.femsante.app.reglages-cycle")) { self.service = service }

    private func requeteBase(_ compte: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: compte]
    }

    private func lire(_ compte: String) -> Data? {
        var requete = requeteBase(compte)
        requete[kSecReturnData as String] = true
        requete[kSecMatchLimit as String] = kSecMatchLimitOne
        var resultat: CFTypeRef?
        guard SecItemCopyMatching(requete as CFDictionary, &resultat) == errSecSuccess else { return nil }
        return resultat as? Data
    }

    private func ecrire(_ data: Data, _ compte: String) {
        SecItemDelete(requeteBase(compte) as CFDictionary)
        var requete = requeteBase(compte)
        requete[kSecValueData as String] = data
        requete[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(requete as CFDictionary, nil)
    }

    func reglages() -> ReglagesCycle {
        guard let data = lire(compteReglages), let lus = try? JSONDecoder().decode(ReglagesCycle.self, from: data) else { return ReglagesCycle() }
        return lus
    }

    func enregistrer(_ reglages: ReglagesCycle) {
        guard let data = try? JSONEncoder().encode(reglages) else { return }
        ecrire(data, compteReglages)
    }

    func invitationDejaVue() -> Bool { lire(compteInvitation) != nil }
    func marquerInvitationVue() { ecrire(Data([1]), compteInvitation) }

    func effacer() {
        SecItemDelete(requeteBase(compteReglages) as CFDictionary)
        SecItemDelete(requeteBase(compteInvitation) as CFDictionary)
    }
}
