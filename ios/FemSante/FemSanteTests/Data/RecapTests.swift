import XCTest
import PDFKit
import Shared
@testable import FemSante

/// Recap medical : lecture en base, pont vers `:shared`, PDF et ViewModel. Chaque test a sa base et son dossier temporaires.
@MainActor
final class RecapTests: XCTestCase {

    private func jour(_ m: Int, _ d: Int) -> JourCalendaire { JourCalendaire(annee: 2026, mois: m, jour: d) }

    private func calendrier() -> Calendar {
        var c = Calendar(identifier: .gregorian); c.timeZone = TimeZone(identifier: "Europe/Paris")!; return c
    }

    private func depots(utilisatrice: String = "1", base existante: BaseChiffree? = nil) throws -> (JournalRepository, CycleRepository, BaseChiffree) {
        let base: BaseChiffree
        if let existante { base = existante } else {
            let dossier = FileManager.default.temporaryDirectory.appending(path: "femsante-recap-\(UUID().uuidString)")
            try FileManager.default.createDirectory(at: dossier, withIntermediateDirectories: true)
            addTeardownBlock { try? FileManager.default.removeItem(at: dossier) }
            base = try BaseDonnees.ouvrirEtMigrer(dossier.appending(path: "t.db").path, Data(repeating: 5, count: 32))
            try base.modifier("INSERT INTO `user` (login) VALUES ('a')")
            try base.modifier("INSERT INTO `user` (login) VALUES ('b')")
        }
        return (JournalRepository(base: base, utilisateur: { utilisatrice }, calendrier: calendrier()),
                CycleRepository(base: base, utilisateur: { utilisatrice }, calendrier: calendrier()), base)
    }

    private func saisir(_ d: JournalRepository, _ j: JourCalendaire, douleur: Int) throws {
        var b = BrouillonJournee()
        b.general.douleur = douleur
        try d.enregistrer(b, le: j, id: nil)
    }

    private func dossierTemporaire() -> URL {
        let d = FileManager.default.temporaryDirectory.appending(path: "femsante-recap-vm-\(UUID().uuidString)", directoryHint: .isDirectory)
        addTeardownBlock { try? FileManager.default.removeItem(at: d) }
        return d
    }

    // MARK: - Lecture

    func testLaLectureRespecteLesBornesInclusivesEtLOrdre() throws {
        let (journal, cycle, _) = try depots()
        for (m, d) in [(9, 29), (10, 1), (11, 15), (12, 30), (12, 31)] { try saisir(journal, jour(m, d), douleur: 4) }
        for (m, d) in [(9, 30), (10, 2), (12, 30), (12, 31)] { try cycle.enregistrer(JourCycle(jour: jour(m, d), estRegles: true)) }
        let donnees = RecapRepository(journal: journal, cycle: cycle).donnees(du: jour(10, 1), au: jour(12, 30))
        XCTAssertEqual(donnees.journees.map(\.jour), [jour(10, 1), jour(11, 15), jour(12, 30)])
        XCTAssertEqual(donnees.cycle.map(\.jour), [jour(10, 2), jour(12, 30)])
    }

    func testChaqueUtilisatriceNeLitQueSesDonnees() throws {
        let (j1, c1, base) = try depots(utilisatrice: "1")
        let (j2, c2, _) = try depots(utilisatrice: "2", base: base)
        try saisir(j1, jour(11, 1), douleur: 3); try saisir(j2, jour(11, 1), douleur: 9)
        try c1.enregistrer(JourCycle(jour: jour(11, 1), estRegles: true))
        let a = RecapRepository(journal: j1, cycle: c1).donnees(du: jour(10, 1), au: jour(12, 1))
        let b = RecapRepository(journal: j2, cycle: c2).donnees(du: jour(10, 1), au: jour(12, 1))
        XCTAssertEqual(a.journees.first?.general?.douleur, 3)
        XCTAssertEqual(b.journees.first?.general?.douleur, 9)
        XCTAssertEqual(a.cycle.count, 1)
        XCTAssertTrue(b.cycle.isEmpty)
    }

    func testPeriodeSansDonneesDonneUnTableauVide() throws {
        let (journal, cycle, _) = try depots()
        let d = RecapRepository(journal: journal, cycle: cycle).donnees(du: jour(1, 1), au: jour(1, 31))
        XCTAssertTrue(d.journees.isEmpty); XCTAssertTrue(d.cycle.isEmpty)
    }

    // MARK: - Pont vers :shared

    func testLeDebutDeLaPeriodeSuitMinusMonths() {
        let k = RecapMedicalKotlin()
        XCTAssertEqual(k.debut(.unMois, fin: JourCalendaire(annee: 2024, mois: 5, jour: 31)), JourCalendaire(annee: 2024, mois: 4, jour: 30))
        XCTAssertEqual(k.debut(.troisMois, fin: JourCalendaire(annee: 2026, mois: 12, jour: 30)), JourCalendaire(annee: 2026, mois: 9, jour: 30))
        XCTAssertEqual(k.debut(.sixMois, fin: JourCalendaire(annee: 2026, mois: 8, jour: 31)), JourCalendaire(annee: 2026, mois: 2, jour: 28))
    }

    func testLeDocumentVientDuCodePartage() {
        let journees = [
            JourneeJournal(id: 1, jour: jour(12, 1), general: EtatGeneral(douleur: 6, coucherMinutes: 23 * 60, leverMinutes: 7 * 60),
                           symptomes: EtatSymptomes(zones: [.bassin], nausees: true, autres: "migraine", constipation: true, bristol: .type2),
                           contexte: EtatContexte(medicamentPris: true), mesures: MesuresCorporelles(poidsKg: 62)),
            JourneeJournal(id: 2, jour: jour(12, 8), general: EtatGeneral(douleur: 2), mesures: MesuresCorporelles(poidsKg: 61))
        ]
        let cycle = [jour(11, 3), jour(12, 1)].map { JourCycle(jour: $0, estRegles: true) }
        let doc = RecapMedicalKotlin().document(donnees: DonneesRecap(journees: journees, cycle: cycle), profil: .regulier,
                                                du: jour(10, 1), au: jour(12, 30), detail: .journal, aujourdhui: jour(12, 30))
        XCTAssertEqual(doc.titre, "Récap de suivi")
        XCTAssertEqual(doc.periode, "Période du 01/10/2026 au 30/12/2026")
        XCTAssertEqual(doc.genereLe, "Généré le 30/12/2026")
        XCTAssertEqual(doc.sections.map(\.titre), ["Cycle", "Symptômes", "Sommeil", "Mesures (évolution)"])
        let champs = Dictionary(uniqueKeysWithValues: doc.sections.flatMap(\.champs).map { ($0.libelle, $0.valeur) })
        XCTAssertEqual(champs["Profil déclaré"], "Réguliers")
        XCTAssertEqual(champs["Longueur moyenne du cycle"], "28 jours")
        XCTAssertEqual(champs["Douleur moyenne"], "4,0/10")
        XCTAssertEqual(champs["Zones les plus fréquentes"], "Bassin (1 j)")
        XCTAssertEqual(champs["Durée moyenne de sommeil"], "8 h 00")
        XCTAssertEqual(champs["Poids"], "62 kg (01/12/2026) → 61 kg (08/12/2026), -1 kg")
        // Le jour de regles seul (03/11) ouvre le journal ; le 01/12 est le deuxieme.
        XCTAssertEqual(doc.journal?.jours.first?.titre, "mar. 03/11 — règles")
        let premier = doc.journal?.jours.dropFirst().first
        XCTAssertEqual(premier?.titre, "mar. 01/12 — douleur 6/10 · Bassin · règles · nausées · sommeil 8 h 00")
        XCTAssertEqual(premier?.details, ["Transit : constipation (type 2 : en forme de saucisse, grumeleuse)", "Notes : migraine"])
    }

    func testSansJournalLeDocumentNEnContientPas() {
        let doc = RecapMedicalKotlin().document(donnees: DonneesRecap(), profil: .irregulier, du: jour(10, 1), au: jour(12, 30),
                                                detail: .synthese, aujourdhui: jour(12, 30))
        XCTAssertNil(doc.journal)
    }

    func testLeTypeDeSellesNonRenseigneNEstPasEnvoye() {
        let j = JourneeJournal(id: 1, jour: jour(12, 1), general: EtatGeneral(douleur: 1),
                               symptomes: EtatSymptomes(constipation: true, bristol: .nonRenseigne))
        let doc = RecapMedicalKotlin().document(donnees: DonneesRecap(journees: [j], cycle: []), profil: .regulier,
                                                du: jour(10, 1), au: jour(12, 30), detail: .journal, aujourdhui: jour(12, 30))
        XCTAssertEqual(doc.journal?.jours.first?.details, ["Transit : constipation"])
    }

    // MARK: - PDF

    private func texte(_ data: Data) -> (pages: Int, texte: String) {
        let pdf = PDFDocument(data: data)!
        return (pdf.pageCount, (0..<pdf.pageCount).compactMap { pdf.page(at: $0)?.string }.joined(separator: "\n"))
    }

    func testLePdfEstValideEtContientLesSections() {
        let doc = RecapMedicalKotlin().document(donnees: DonneesRecap(), profil: .regulier, du: jour(10, 1), au: jour(12, 30),
                                                detail: .synthese, aujourdhui: jour(12, 30))
        let (pages, contenu) = texte(GenerateurPdfRecap().generer(doc))
        XCTAssertEqual(pages, 1)
        for attendu in ["Récap de suivi", "Cycle", "Symptômes", "Sommeil", "Mesures (évolution)", "aucune mesure sur la période", "Généré par FemSanté"] {
            XCTAssertTrue(contenu.contains(attendu), "manque : \(attendu)")
        }
        XCTAssertFalse(contenu.contains("Journal jour par jour"))
    }

    func testUnLongJournalPasseSurPlusieursPagesAvecLePiedDePageSurChacune() {
        let journees = (0..<150).map { i in
            JourneeJournal(id: Int64(i + 1), jour: JourCalendaire(jourEpoch: 20_000 + Int64(i)), general: EtatGeneral(douleur: i % 10 + 1),
                           symptomes: EtatSymptomes(zones: [.bassin], autres: "Une note assez longue pour occuper la ligne de détail du jour"))
        }
        let doc = RecapMedicalKotlin().document(donnees: DonneesRecap(journees: journees, cycle: []), profil: .regulier,
                                                du: JourCalendaire(jourEpoch: 20_000), au: JourCalendaire(jourEpoch: 20_150),
                                                detail: .journal, aujourdhui: JourCalendaire(jourEpoch: 20_150))
        let pdf = PDFDocument(data: GenerateurPdfRecap().generer(doc))!
        XCTAssertGreaterThan(pdf.pageCount, 3)
        for i in 0..<pdf.pageCount {
            XCTAssertTrue(pdf.page(at: i)?.string?.contains("Généré par FemSanté") == true, "pied de page absent page \(i + 1)")
        }
    }

    func testUnJournalVideAfficheLeMessage() {
        let doc = RecapMedicalKotlin().document(donnees: DonneesRecap(), profil: .regulier, du: jour(10, 1), au: jour(12, 30),
                                                detail: .journal, aujourdhui: jour(12, 30))
        XCTAssertTrue(texte(GenerateurPdfRecap().generer(doc)).texte.contains("Aucune saisie sur la période."))
    }

    // MARK: - ViewModel

    private struct SourceFixe: RecapSource {
        var donnees = DonneesRecap()
        func donnees(du debut: JourCalendaire, au fin: JourCalendaire) -> DonneesRecap { donnees }
    }
    private struct ReglagesFixes: ReglagesCycleSource {
        func reglages() -> ReglagesCycle { ReglagesCycle(profil: .regulier) }
        func enregistrer(_ reglages: ReglagesCycle) {}
    }

    func testLeViewModelCreeUnPdfDatePuLEfface() throws {
        let dossier = dossierTemporaire()
        let vm = RecapViewModel(source: SourceFixe(), reglages: ReglagesFixes(), dossier: dossier, aujourdhui: { self.jour(12, 30) })
        XCTAssertTrue(vm.creer())
        let fichier = try XCTUnwrap(vm.fichier)
        XCTAssertEqual(fichier.lastPathComponent, "recap-suivi-2026-12-30.pdf")
        XCTAssertNotNil(PDFDocument(url: fichier))
        vm.effacer()
        XCTAssertNil(vm.fichier)
        XCTAssertFalse(FileManager.default.fileExists(atPath: fichier.path))
    }

    func testUnNouveauRecapRemplaceLAncien() throws {
        let dossier = dossierTemporaire()
        var jourCourant = jour(12, 30)
        let vm = RecapViewModel(source: SourceFixe(), reglages: ReglagesFixes(), dossier: dossier, aujourdhui: { jourCourant })
        vm.creer()
        jourCourant = jour(12, 31)
        vm.creer()
        XCTAssertEqual(try FileManager.default.contentsOfDirectory(atPath: dossier.path), ["recap-suivi-2026-12-31.pdf"])
    }

    func testLePdfCreeEstDansUnDossierTemporaire() throws {
        let vm = RecapViewModel(source: SourceFixe(), reglages: ReglagesFixes(), dossier: dossierTemporaire())
        vm.creer()
        let fichier = try XCTUnwrap(vm.fichier)
        XCTAssertTrue(FileManager.default.fileExists(atPath: fichier.path))
        XCTAssertFalse(fichier.path.contains("/Documents/"), "pas de dossier visible dans Fichiers ni sauvegarde")
    }

    func testSansBaseOuSansCompteLeRecapEchoue() {
        let sansBase = RecapViewModel(source: nil, reglages: ReglagesFixes(), dossier: dossierTemporaire())
        XCTAssertFalse(sansBase.creer())
        XCTAssertEqual(sansBase.erreur, "Impossible de générer le récap pour le moment.")
        XCTAssertNil(sansBase.fichier)
        let sansCompte = RecapViewModel(source: SourceFixe(), reglages: ReglagesFixes(), peutGenerer: false, dossier: dossierTemporaire())
        XCTAssertFalse(sansCompte.creer())
        XCTAssertNotNil(sansCompte.erreur)
    }

    func testLesChoixParDefautSontCeuxDAndroid() {
        let vm = RecapViewModel(source: nil, reglages: ReglagesFixes(), dossier: dossierTemporaire())
        XCTAssertEqual(vm.periode, .troisMois)
        XCTAssertEqual(vm.detail, .synthese)
        XCTAssertEqual(PeriodeRecap.allCases.map(\.libelle), ["1 mois", "3 mois", "6 mois"])
        XCTAssertEqual(DetailRecap.allCases.map(\.libelle), ["Synthèse seule", "Synthèse + journal jour par jour"])
    }
}
