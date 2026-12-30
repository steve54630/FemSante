import Foundation

/// Un jour du calendrier, sans heure ni fuseau : le nombre de jours depuis le 1er janvier 1970 (UTC),
/// la meme representation que `LocalDate.toEpochDay()` cote Android. C'est ce que prend le calcul du
/// cycle partage (`:shared`), qui n'a pas de type date dans le code commun.
struct JourCalendaire: Hashable, Comparable, Codable {
    let jourEpoch: Int64

    init(jourEpoch: Int64) { self.jourEpoch = jourEpoch }

    /// Jour civil (calendrier gregorien proleptique), par arithmetique pure : pas de `Calendar`, donc
    /// aucun effet du fuseau ni de l'heure d'ete.
    init(annee: Int, mois: Int, jour: Int) {
        let a = Int64(mois <= 2 ? annee - 1 : annee)
        let ere = (a >= 0 ? a : a - 399) / 400
        let anneeDeLEre = a - ere * 400
        let m = Int64(mois)
        let jourDeLAnnee = (153 * (m > 2 ? m - 3 : m + 9) + 2) / 5 + Int64(jour) - 1
        let jourDeLEre = anneeDeLEre * 365 + anneeDeLEre / 4 - anneeDeLEre / 100 + jourDeLAnnee
        jourEpoch = ere * 146_097 + jourDeLEre - 719_468
    }

    /// Le jour **local** d'une date (celui que voit l'utilisatrice).
    init(_ date: Date, calendrier: Calendar = .current) {
        let c = calendrier.dateComponents([.year, .month, .day], from: date)
        self.init(annee: c.year ?? 1970, mois: c.month ?? 1, jour: c.day ?? 1)
    }

    static func aujourdhui(calendrier: Calendar = .current) -> JourCalendaire { JourCalendaire(Date(), calendrier: calendrier) }

    /// « AAAA-MM-JJ » (format des fichiers de cas communs).
    init?(iso: String) {
        let p = iso.split(separator: "-").compactMap { Int($0) }
        guard p.count == 3, (1...12).contains(p[1]), (1...31).contains(p[2]) else { return nil }
        self.init(annee: p[0], mois: p[1], jour: p[2])
    }

    var composants: (annee: Int, mois: Int, jour: Int) {
        let z = jourEpoch + 719_468
        let ere = (z >= 0 ? z : z - 146_096) / 146_097
        let jourDeLEre = z - ere * 146_097
        let anneeDeLEre = (jourDeLEre - jourDeLEre / 1460 + jourDeLEre / 36_524 - jourDeLEre / 146_096) / 365
        let jourDeLAnnee = jourDeLEre - (365 * anneeDeLEre + anneeDeLEre / 4 - anneeDeLEre / 100)
        let mp = (5 * jourDeLAnnee + 2) / 153
        let jour = jourDeLAnnee - (153 * mp + 2) / 5 + 1
        let mois = mp < 10 ? mp + 3 : mp - 9
        let annee = anneeDeLEre + ere * 400 + (mois <= 2 ? 1 : 0)
        return (Int(annee), Int(mois), Int(jour))
    }

    var iso: String {
        let c = composants
        return String(format: "%04d-%02d-%02d", c.annee, c.mois, c.jour)
    }

    func ajouter(jours: Int) -> JourCalendaire { JourCalendaire(jourEpoch: jourEpoch + Int64(jours)) }

    static func < (a: JourCalendaire, b: JourCalendaire) -> Bool { a.jourEpoch < b.jourEpoch }

    // MARK: - Format de stockage d'Android

    /// Android garde chaque jour comme l'horodatage (millisecondes) de **minuit local**
    /// (`date`, tables `daily_entry` et `cycle_day`). On garde le meme format pour que la base reste
    /// comparable.
    func millisMinuitLocal(calendrier: Calendar = .current) -> Int64 {
        let c = composants
        let date = calendrier.date(from: DateComponents(year: c.annee, month: c.mois, day: c.jour)) ?? Date(timeIntervalSince1970: 0)
        return Int64((date.timeIntervalSince1970 * 1000).rounded())
    }

    init(millisMinuitLocal millis: Int64, calendrier: Calendar = .current) {
        self.init(Date(timeIntervalSince1970: Double(millis) / 1000), calendrier: calendrier)
    }
}
