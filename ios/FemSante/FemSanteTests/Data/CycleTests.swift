import XCTest
import Shared
@testable import FemSante

/// Cycle : jours calendaires, cas communs avec Android (le meme code Kotlin), stockage chiffre.
@MainActor
final class CycleTests: XCTestCase {

    // MARK: - Jours calendaires

    func testLesJoursCorrespondentAuxJoursEpochDAndroid() {
        XCTAssertEqual(JourCalendaire(annee: 1970, mois: 1, jour: 1).jourEpoch, 0)
        XCTAssertEqual(JourCalendaire(annee: 2024, mois: 1, jour: 1).jourEpoch, 19_723, "valeur de LocalDate.of(2024,1,1).toEpochDay()")
        XCTAssertEqual(JourCalendaire(annee: 2000, mois: 2, jour: 29).jourEpoch, 11_016)
        XCTAssertEqual(JourCalendaire(annee: 1969, mois: 12, jour: 31).jourEpoch, -1)
    }

    func testAllerRetourJourEtDateSurPlusieursSiecles() {
        var jour = JourCalendaire(annee: 1899, mois: 12, jour: 25)
        for _ in 0..<(365 * 250) {
            let c = jour.composants
            XCTAssertEqual(JourCalendaire(annee: c.annee, mois: c.mois, jour: c.jour), jour)
            jour = jour.ajouter(jours: 1)
        }
        XCTAssertEqual(JourCalendaire(iso: "2024-02-29")?.ajouter(jours: 1).iso, "2024-03-01")
        XCTAssertNil(JourCalendaire(iso: "pas une date"))
    }

    func testLeJourLocalNeDependPasDeLHeure() {
        var calendrier = Calendar(identifier: .gregorian)
        calendrier.timeZone = TimeZone(identifier: "Pacific/Auckland")!
        let tard = calendrier.date(from: DateComponents(year: 2024, month: 3, day: 10, hour: 23, minute: 59))!
        let tot = calendrier.date(from: DateComponents(year: 2024, month: 3, day: 10, hour: 0, minute: 1))!
        XCTAssertEqual(JourCalendaire(tard, calendrier: calendrier), JourCalendaire(tot, calendrier: calendrier))
        XCTAssertEqual(JourCalendaire(tard, calendrier: calendrier).iso, "2024-03-10")
    }

    func testLeFormatDeStockageEstLeMinuitLocalEnMillisecondesCommeAndroid() {
        var calendrier = Calendar(identifier: .gregorian)
        calendrier.timeZone = TimeZone(identifier: "Europe/Paris")!
        let jour = JourCalendaire(annee: 2024, mois: 1, jour: 1)
        // Minuit a Paris (UTC+1 en hiver) = 2023-12-31 23:00 UTC.
        XCTAssertEqual(jour.millisMinuitLocal(calendrier: calendrier), 1_704_063_600_000)
        XCTAssertEqual(JourCalendaire(millisMinuitLocal: 1_704_063_600_000, calendrier: calendrier), jour)
    }

    // MARK: - Cas communs Android / iOS (calcul Kotlin partage)

    private struct Cas: Decodable {
        struct Phase: Decodable {
            let nom: String, profil: String, longueurCycle: Int, longueurRegles: Int
            let regles: [String], cible: String, phase: String
        }
        struct Prevision: Decodable {
            let nom: String, profil: String, longueurCycle: Int, longueurRegles: Int, horizon: Int
            let regles: [String], prevues: [String]
        }
        let phases: [Phase]
        let previsions: [Prevision]
    }

    private func cas() throws -> Cas {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "cycle_cases", withExtension: "json"), "fichier absent : build Debug seulement")
        return try JSONDecoder().decode(Cas.self, from: Data(contentsOf: url))
    }

    private func reglages(_ profil: String, _ cycle: Int, _ regles: Int) throws -> ReglagesCycle {
        ReglagesCycle(profil: try XCTUnwrap(ProfilCycle(rawValue: profil)), longueurCycle: cycle, longueurRegles: regles, estRenseigne: true)
    }

    private func jours(_ iso: [String]) throws -> Set<JourCalendaire> {
        Set(try iso.map { try XCTUnwrap(JourCalendaire(iso: $0), $0) })
    }

    func testLesPhasesCorrespondentAuxCasCommunsAvecAndroid() throws {
        let fichier = try cas()
        XCTAssertGreaterThanOrEqual(fichier.phases.count, 20)
        for cas in fichier.phases {
            let phase = CalculCycleKotlin().phase(joursRegles: try jours(cas.regles), cible: try XCTUnwrap(JourCalendaire(iso: cas.cible)),
                                                  reglages: try reglages(cas.profil, cas.longueurCycle, cas.longueurRegles))
            let attendue: PhaseCycle? = switch cas.phase {
            case "MENSTRUELLE": .menstruelle
            case "FOLLICULAIRE": .folliculaire
            case "OVULATION": .ovulation
            case "LUTEALE": .luteale
            case "INDETERMINEE": .indeterminee
            default: nil // « AUCUNE »
            }
            XCTAssertEqual(phase, attendue, cas.nom)
        }
    }

    func testLesPrevisionsCorrespondentAuxCasCommunsAvecAndroid() throws {
        let fichier = try cas()
        XCTAssertGreaterThanOrEqual(fichier.previsions.count, 10)
        for cas in fichier.previsions {
            let prevues = CalculCycleKotlin().previsions(joursRegles: try jours(cas.regles),
                                                         reglages: try reglages(cas.profil, cas.longueurCycle, cas.longueurRegles),
                                                         horizon: cas.horizon)
            XCTAssertEqual(prevues, try jours(cas.prevues), cas.nom)
        }
    }

    // MARK: - Base chiffree

    private func dossierTemporaire() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appending(path: "femsante-test-\(UUID().uuidString)", directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        addTeardownBlock { try? FileManager.default.removeItem(at: url) }
        return url
    }

    private let cle = Data(repeating: 0xAB, count: 32)

    func testLeFichierDeLaBaseEstReellementChiffre() throws {
        let chemin = try dossierTemporaire().appending(path: "test.db").path
        let base = try BaseDonnees.ouvrirEtMigrer(chemin, cle)
        try base.modifier("INSERT INTO `user` (login) VALUES (?)", [.texte("mot-secret-de-test@example.org")])

        let octets = try Data(contentsOf: URL(fileURLWithPath: chemin))
        XCTAssertGreaterThan(octets.count, 4096)
        XCTAssertNotEqual(octets.prefix(15), Data("SQLite format 3".utf8), "en-tete SQLite en clair : la base n'est pas chiffree")
        XCTAssertNil(octets.range(of: Data("cycle_day".utf8)), "nom de table lisible dans le fichier")
        XCTAssertNil(octets.range(of: Data("mot-secret-de-test".utf8)), "donnee lisible dans le fichier")
    }

    func testUneMauvaiseCleEstRefusee() throws {
        let chemin = try dossierTemporaire().appending(path: "test.db").path
        _ = try BaseDonnees.ouvrirEtMigrer(chemin, cle)
        XCTAssertThrowsError(try BaseChiffree(chemin: chemin, cle: Data(repeating: 0x01, count: 32))) {
            XCTAssertEqual($0 as? ErreurBase, .cleInvalide)
        }
    }

    func testLesDonneesSurvivent_aLaReouverture() throws {
        let chemin = try dossierTemporaire().appending(path: "test.db").path
        do {
            let base = try BaseDonnees.ouvrirEtMigrer(chemin, cle)
            try base.modifier("INSERT INTO `user` (login) VALUES (?)", [.texte("a@b.c")])
        }
        let base = try BaseDonnees.ouvrirEtMigrer(chemin, cle)
        XCTAssertEqual(try base.lignes("SELECT login FROM `user`").first?["login"]?.texte, "a@b.c")
        XCTAssertEqual(base.versionSchema, MigrationsBase.migrations.count)
    }

    func testLaTransactionAnnuleTout_enCasDErreur() throws {
        let base = try BaseDonnees.ouvrirEtMigrer(try dossierTemporaire().appending(path: "t.db").path, cle)
        struct Boum: Error {}
        XCTAssertThrowsError(try base.transaction {
            try base.modifier("INSERT INTO `user` (login) VALUES ('x')")
            throw Boum()
        })
        XCTAssertTrue(try base.lignes("SELECT * FROM `user`").isEmpty)
    }

    func testLesCleEtrangeresSontActivesEtLaSuppressionEstEnCascade() throws {
        let base = try BaseDonnees.ouvrirEtMigrer(try dossierTemporaire().appending(path: "t.db").path, cle)
        XCTAssertThrowsError(try base.modifier("INSERT INTO daily_entry (user_id, date) VALUES ('999', 1)"), "utilisatrice inexistante")
        try base.modifier("INSERT INTO `user` (login) VALUES ('a')")
        let id = String(base.derniereLigneInseree)
        try base.modifier("INSERT INTO daily_entry (user_id, date) VALUES (?, 1)", [.texte(id)])
        let entree = base.derniereLigneInseree
        try base.modifier("INSERT INTO general_state (entry_id, is_tired, pain_level) VALUES (?, 0, 3)", [.entier(entree)])
        try base.modifier("DELETE FROM `user`")
        XCTAssertTrue(try base.lignes("SELECT * FROM general_state").isEmpty, "suppression en cascade")
    }

    func testEffacerToutSupprimeLeFichierEtLesCopiesIllisibles() throws {
        let dossier = try dossierTemporaire()
        for nom in ["femsante.db", "femsante.db-wal", "femsante.db.illisible-1"] {
            try Data([1]).write(to: dossier.appending(path: nom))
        }
        // Jamais `TrousseauCleBase()` ici : les tests tournent dans l'appli, donc effaceraient la VRAIE cle du
        // simulateur et la base de l'utilisateur deviendrait illisible a chaque ⌘U.
        let cle = TrousseauCleBase(service: "fr.femsante.tests.effacer.\(UUID().uuidString)")
        let autre = TrousseauCleBase(service: "fr.femsante.tests.autre.\(UUID().uuidString)")
        addTeardownBlock { cle.effacer(); autre.effacer() }
        _ = try cle.obtenir(); _ = try autre.obtenir()

        BaseDonnees.effacerTout(dossier: dossier, cle: cle)

        XCTAssertTrue(try FileManager.default.contentsOfDirectory(atPath: dossier.path).isEmpty)
        XCTAssertNil(cle.lire(), "la cle est effacee avec la base")
        XCTAssertNotNil(autre.lire(), "une autre cle du Trousseau n'est pas touchee")
    }

    // MARK: - Dépôt de cycle

    private func depot(_ base: BaseChiffree, utilisateur: String = "1") -> CycleRepository {
        var calendrier = Calendar(identifier: .gregorian)
        calendrier.timeZone = TimeZone(identifier: "Europe/Paris")!
        return CycleRepository(base: base, utilisateur: { utilisateur }, calendrier: calendrier)
    }

    func testLeDepotEnregistreRelitEtRemplaceUnJour() throws {
        let base = try BaseDonnees.ouvrirEtMigrer(try dossierTemporaire().appending(path: "t.db").path, cle)
        let cycle = depot(base)
        let jour = JourCalendaire(annee: 2024, mois: 3, jour: 10)

        XCTAssertNil(cycle.jour(jour))
        try cycle.enregistrer(JourCycle(jour: jour, estRegles: true, flux: .moyen, spotting: false))
        XCTAssertEqual(cycle.jour(jour), JourCycle(jour: jour, estRegles: true, flux: .moyen))

        try cycle.enregistrer(JourCycle(jour: jour, estRegles: false, flux: .abondant, spotting: true))
        let relu = try XCTUnwrap(cycle.jour(jour))
        XCTAssertFalse(relu.estRegles)
        XCTAssertNil(relu.flux, "le flux n'a de sens que pendant les regles")
        XCTAssertTrue(relu.spotting)
        XCTAssertEqual(try base.lignes("SELECT count(*) AS n FROM cycle_day").first?["n"]?.entier, 1, "une seule ligne par jour")
    }

    func testLesJoursReglesEtSaisisSontDistincts() throws {
        let base = try BaseDonnees.ouvrirEtMigrer(try dossierTemporaire().appending(path: "t.db").path, cle)
        let cycle = depot(base)
        let a = JourCalendaire(annee: 2024, mois: 3, jour: 10)
        try cycle.enregistrer(JourCycle(jour: a, estRegles: true))
        try cycle.enregistrer(JourCycle(jour: a.ajouter(jours: 1), estRegles: false, spotting: true))
        XCTAssertEqual(cycle.joursRegles(), [a])
        XCTAssertEqual(cycle.joursSaisis(), [a, a.ajouter(jours: 1)])
        try cycle.supprimer(a)
        XCTAssertTrue(cycle.joursRegles().isEmpty)
    }

    func testChaqueUtilisatriceNeVoitQueSesJours() throws {
        let base = try BaseDonnees.ouvrirEtMigrer(try dossierTemporaire().appending(path: "t.db").path, cle)
        let jour = JourCalendaire(annee: 2024, mois: 3, jour: 10)
        try depot(base, utilisateur: "1").enregistrer(JourCycle(jour: jour, estRegles: true))
        XCTAssertTrue(depot(base, utilisateur: "2").joursSaisis().isEmpty)
        XCTAssertEqual(depot(base, utilisateur: "1").joursRegles(), [jour])
    }

    func testLaPhaseActuelleUtiliseLeCalculPartage() throws {
        let base = try BaseDonnees.ouvrirEtMigrer(try dossierTemporaire().appending(path: "t.db").path, cle)
        let cycle = depot(base)
        let debut = JourCalendaire(annee: 2024, mois: 1, jour: 1)
        try cycle.enregistrer(JourCycle(jour: debut, estRegles: true))

        struct Reglages: ReglagesCycleSource {
            let valeur: ReglagesCycle
            func reglages() -> ReglagesCycle { valeur }
            func enregistrer(_ reglages: ReglagesCycle) {}
        }
        let regulier = PhaseCycleActuelle(cycle: cycle, reglages: Reglages(valeur: ReglagesCycle(profil: .regulier, estRenseigne: true)), calcul: CalculCycleKotlin())
        XCTAssertEqual(regulier.phase(le: debut.ajouter(jours: 2)), .menstruelle)
        XCTAssertEqual(regulier.phase(le: debut.ajouter(jours: 14)), .ovulation)
        let pilule = PhaseCycleActuelle(cycle: cycle, reglages: Reglages(valeur: ReglagesCycle(profil: .absentOuPilule, estRenseigne: true)), calcul: CalculCycleKotlin())
        XCTAssertNil(pilule.phase(le: debut), "profil absent ou pilule : aucune phase affichee")
    }

    // MARK: - Garde-fou de schema (Android)

    func testLeSchemaIOSCorrespondAuSchemaExporteParAndroid() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "schema_android", withExtension: "json"), "fichier absent : build Debug seulement")
        let android = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])["database"] as? [String: Any]
        let version = try XCTUnwrap(android?["version"] as? Int)
        XCTAssertEqual(version, MigrationsBase.versionAndroidSuivie,
                       "Android est passe en v\(version) : ajoute la migration iOS correspondante dans MigrationsBase, puis mets versionAndroidSuivie a jour")

        let base = try BaseDonnees.ouvrirEtMigrer(try dossierTemporaire().appending(path: "t.db").path, cle)
        let entites = try XCTUnwrap(android?["entities"] as? [[String: Any]])
        XCTAssertEqual(entites.count, 8)

        for entite in entites {
            let table = try XCTUnwrap(entite["tableName"] as? String)
            // Colonnes : nom, type, NOT NULL.
            let colonnes = try base.lignes("PRAGMA table_info(`\(table)`)")
            let iOS = Dictionary(uniqueKeysWithValues: colonnes.map { ($0["name"]!.texte!, ($0["type"]!.texte!, $0["notnull"]!.entier! == 1)) })
            let champs = try XCTUnwrap(entite["fields"] as? [[String: Any]])
            XCTAssertEqual(Set(iOS.keys), Set(champs.compactMap { $0["columnName"] as? String }), "colonnes de \(table)")
            for champ in champs {
                let nom = champ["columnName"] as! String
                XCTAssertEqual(iOS[nom]?.0, champ["affinity"] as? String, "type de \(table).\(nom)")
                XCTAssertEqual(iOS[nom]?.1, champ["notNull"] as? Bool, "NOT NULL de \(table).\(nom)")
            }
            // Index (noms, unicite, colonnes).
            let indexAndroid = (entite["indices"] as? [[String: Any]] ?? []).map { ($0["name"] as! String, $0["unique"] as! Bool, $0["columnNames"] as! [String]) }
            for (nom, unique, cols) in indexAndroid {
                let liste = try base.lignes("PRAGMA index_list(`\(table)`)").first { $0["name"]?.texte == nom }
                XCTAssertNotNil(liste, "index \(nom) absent")
                XCTAssertEqual(liste?["unique"]?.entier == 1, unique, "unicite de \(nom)")
                let colsIOS = try base.lignes("PRAGMA index_info(`\(nom)`)").compactMap { $0["name"]?.texte }
                XCTAssertEqual(colsIOS, cols, "colonnes de \(nom)")
            }
            // Cles etrangeres.
            let fkAndroid = (entite["foreignKeys"] as? [[String: Any]] ?? []).map {
                "\(($0["columns"] as! [String]).joined())->\($0["table"] as! String).\(($0["referencedColumns"] as! [String]).joined()) \($0["onDelete"] as! String)"
            }.sorted()
            let fkIOS = try base.lignes("PRAGMA foreign_key_list(`\(table)`)").map {
                "\($0["from"]!.texte!)->\($0["table"]!.texte!).\($0["to"]!.texte!) \($0["on_delete"]!.texte!)"
            }.sorted()
            XCTAssertEqual(fkIOS, fkAndroid, "cles etrangeres de \(table)")
        }
        // Aucune table en trop cote iOS (hors tables internes de SQLite).
        let tablesIOS = try base.lignes("SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%'").compactMap { $0["name"]?.texte }
        XCTAssertEqual(Set(tablesIOS), Set(entites.compactMap { $0["tableName"] as? String }))
    }
}
