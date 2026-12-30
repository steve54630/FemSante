import XCTest
@testable import FemSante

/// Cle de chiffrement (Trousseau), reglages, comptes et changement d'heure : ce qui touche la donnee de sante.
@MainActor
final class CleEtUtilisatriceTests: XCTestCase {

    /// Un service de Trousseau propre a chaque test, efface a la fin : la vraie cle de l'appli n'est jamais touchee.
    private func trousseau() -> TrousseauCleBase {
        let trousseau = TrousseauCleBase(service: "fr.femsante.tests.\(UUID().uuidString)")
        addTeardownBlock { trousseau.effacer() }
        return trousseau
    }

    private func dossier() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: "femsante-cle-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return url
    }

    // MARK: - Cle

    func testLaCleEstCreeUneFoisPuisReutilisee() throws {
        let trousseau = trousseau()
        XCTAssertNil(trousseau.lire())
        let premiere = try trousseau.obtenir()
        XCTAssertTrue(premiere.creee)
        XCTAssertEqual(premiere.cle.count, 32, "256 bits")
        let seconde = try trousseau.obtenir()
        XCTAssertFalse(seconde.creee)
        XCTAssertEqual(seconde.cle, premiere.cle)
        XCTAssertNotEqual(premiere.cle, Data(repeating: 0, count: 32), "pas une cle vide")
    }

    func testDeuxInstallationsNOntPasLaMemeCle() throws {
        XCTAssertNotEqual(try trousseau().obtenir().cle, try trousseau().obtenir().cle)
    }

    func testEffacerSupprimeLaCle() throws {
        let trousseau = trousseau()
        _ = try trousseau.obtenir()
        trousseau.effacer()
        XCTAssertNil(trousseau.lire())
    }

    func testLaBaseSeRouvreAvecLaCleDuTrousseau() throws {
        let dossier = try dossier(), trousseau = trousseau()
        let premiere = try BaseDonnees.ouvrir(dossier: dossier, cle: trousseau)
        XCTAssertFalse(premiere.reinitialisee)
        try premiere.base.modifier("INSERT INTO `user` (login) VALUES ('a@b.c')")

        let seconde = try BaseDonnees.ouvrir(dossier: dossier, cle: trousseau)
        XCTAssertFalse(seconde.reinitialisee)
        XCTAssertEqual(try seconde.base.lignes("SELECT login FROM `user`").first?["login"]?.texte, "a@b.c")
    }

    func testCleDuTrousseauPerdue_lAncienneBaseEstMiseDeCoteEtUneNeuveLaRemplace() throws {
        let dossier = try dossier(), trousseau = trousseau()
        do {
            let ouverte = try BaseDonnees.ouvrir(dossier: dossier, cle: trousseau)
            try ouverte.base.modifier("INSERT INTO `user` (login) VALUES ('a@b.c')")
        }
        trousseau.effacer() // reinstallation, ou restauration sur un autre appareil

        let apres = try BaseDonnees.ouvrir(dossier: dossier, cle: trousseau)
        XCTAssertTrue(apres.reinitialisee, "l'ecran doit pouvoir le dire")
        XCTAssertTrue(try apres.base.lignes("SELECT * FROM `user`").isEmpty, "base neuve")
        let fichiers = try FileManager.default.contentsOfDirectory(atPath: dossier.path)
        XCTAssertTrue(fichiers.contains { $0.hasPrefix("femsante.db.illisible-") }, "ancienne base conservee, pas detruite")
        XCTAssertNotNil(trousseau.lire(), "une nouvelle cle a ete creee")
    }

    func testCleDifferenteDeCelleDuFichier_memeResultat() throws {
        let dossier = try dossier()
        let ancienne = trousseau(), nouvelle = trousseau()
        _ = try BaseDonnees.ouvrir(dossier: dossier, cle: ancienne)
        let apres = try BaseDonnees.ouvrir(dossier: dossier, cle: nouvelle) // cle existante, mais pas celle du fichier
        XCTAssertTrue(apres.reinitialisee)
        let fichiers = try FileManager.default.contentsOfDirectory(atPath: dossier.path)
        XCTAssertEqual(fichiers.filter { $0.hasPrefix("femsante.db.illisible-") }.count, 1)
    }

    // MARK: - Reglages du cycle

    func testLesReglagesDuCycleSontRelusEtEffaces() {
        let reglages = TrousseauReglagesCycle(service: "fr.femsante.tests.reglages.\(UUID().uuidString)")
        addTeardownBlock { reglages.effacer() }
        XCTAssertEqual(reglages.reglages(), ReglagesCycle(), "valeurs par defaut : irregulier, 28, 5, non renseigne")
        let choisis = ReglagesCycle(profil: .regulier, longueurCycle: 30, longueurRegles: 4, estRenseigne: true)
        reglages.enregistrer(choisis)
        XCTAssertEqual(reglages.reglages(), choisis)
        reglages.enregistrer(ReglagesCycle(profil: .absentOuPilule, estRenseigne: true))
        XCTAssertEqual(reglages.reglages().profil, .absentOuPilule, "l'enregistrement remplace")
        reglages.effacer()
        XCTAssertEqual(reglages.reglages(), ReglagesCycle())
    }

    // MARK: - Utilisatrices

    func testLIdentifiantDUneUtilisatriceEstCreeUneFoisEtStable() throws {
        let base = try BaseDonnees.ouvrirEtMigrer(try dossier().appending(path: "t.db").path, Data(repeating: 3, count: 32))
        let depot = UtilisateurRepository(base: base)
        let a = try depot.identifiant(pour: "a@example.org")
        XCTAssertEqual(try depot.identifiant(pour: "a@example.org"), a, "meme compte, meme identifiant")
        let b = try depot.identifiant(pour: "b@example.org")
        XCTAssertNotEqual(a, b)
        XCTAssertEqual(try base.lignes("SELECT count(*) AS n FROM `user`").first?["n"]?.entier, 2)
        XCTAssertNotNil(Int(a), "c'est l'id numerique de la ligne, en texte, comme Android")
    }

    func testSupprimerUneUtilisatriceEffaceSonCycleEtSonJournal() throws {
        let base = try BaseDonnees.ouvrirEtMigrer(try dossier().appending(path: "t.db").path, Data(repeating: 3, count: 32))
        let id = try UtilisateurRepository(base: base).identifiant(pour: "a@example.org")
        let depot = CycleRepository(base: base, utilisateur: { id })
        try depot.enregistrer(JourCycle(jour: JourCalendaire(annee: 2024, mois: 3, jour: 1), estRegles: true))
        try base.modifier("INSERT INTO daily_entry (user_id, date) VALUES (?, 1)", [.texte(id)])
        try base.modifier("DELETE FROM `user` WHERE id = ?", [.texte(id)])
        XCTAssertTrue(try base.lignes("SELECT * FROM daily_entry").isEmpty, "journal efface en cascade")
        // Ecart connu d'Android, reproduit : `cycle_day` n'a pas de cle etrangere, ses lignes survivent.
        XCTAssertEqual(try base.lignes("SELECT * FROM cycle_day").count, 1)
    }

    // MARK: - Changement d'heure

    private func calendrier(_ zone: String) -> Calendar {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: zone)!
        return c
    }

    func testChaqueJourDeLAnneeFaitLAllerRetourEnMillisParisAvecChangementsDHeure() {
        let paris = calendrier("Europe/Paris")
        var jour = JourCalendaire(annee: 2024, mois: 1, jour: 1)
        for _ in 0..<366 {
            XCTAssertEqual(JourCalendaire(millisMinuitLocal: jour.millisMinuitLocal(calendrier: paris), calendrier: paris), jour, jour.iso)
            jour = jour.ajouter(jours: 1)
        }
    }

    func testLesJoursDeChangementDHeureOntLeBonMinuit() {
        let paris = calendrier("Europe/Paris")
        let printemps = JourCalendaire(annee: 2024, mois: 3, jour: 31) // 02:00 -> 03:00, minuit a UTC+1
        let automne = JourCalendaire(annee: 2024, mois: 10, jour: 27)  // minuit a UTC+2
        XCTAssertEqual(printemps.millisMinuitLocal(calendrier: paris), 1_711_839_600_000) // 2024-03-30 23:00 UTC
        XCTAssertEqual(automne.millisMinuitLocal(calendrier: paris), 1_729_980_000_000)   // 2024-10-26 22:00 UTC
        XCTAssertEqual(printemps.ajouter(jours: 1).millisMinuitLocal(calendrier: paris) - printemps.millisMinuitLocal(calendrier: paris),
                       23 * 3_600_000, "ce jour-la ne dure que 23 h")
    }

    func testUnJourSansMinuitResteLeMemeJour() {
        // Sao Paulo, 4 novembre 2018 : a minuit les horloges avancaient d'une heure, minuit n'a pas existe.
        let saoPaulo = calendrier("America/Sao_Paulo")
        let jour = JourCalendaire(annee: 2018, mois: 11, jour: 4)
        XCTAssertEqual(JourCalendaire(millisMinuitLocal: jour.millisMinuitLocal(calendrier: saoPaulo), calendrier: saoPaulo), jour)
    }
}
