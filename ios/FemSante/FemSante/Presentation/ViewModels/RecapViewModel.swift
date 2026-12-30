import Foundation
import Observation

/// « Recap pour mon medecin » : les choix, puis la creation du PDF dans un dossier prive et temporaire.
/// Tout reste sur l'appareil ; le partage est une action explicite de la personne (feuille de partage du systeme).
@MainActor @Observable
final class RecapViewModel {
    var periode: PeriodeRecap = .troisMois
    var detail: DetailRecap = .synthese
    /// Le PDF cree, une fois pret.
    private(set) var fichier: URL?
    private(set) var erreur: String?

    static let messageErreur = "Impossible de générer le récap pour le moment."
    static let notePrivee = "🔒 Généré sur ton téléphone. Rien n'est envoyé à nos serveurs — tu choisis toi-même avec qui le partager."

    private let source: RecapSource?
    private let reglages: ReglagesCycleSource
    private let peutGenerer: Bool
    private let dossier: URL
    private let aujourdhui: () -> JourCalendaire
    private let kotlin = RecapMedicalKotlin()

    init(source: RecapSource?, reglages: ReglagesCycleSource, peutGenerer: Bool = true,
         dossier: URL = FileManager.default.temporaryDirectory.appending(path: "FemSante-recaps", directoryHint: .isDirectory),
         aujourdhui: @escaping () -> JourCalendaire = { .aujourdhui() }) {
        self.source = source
        self.reglages = reglages
        self.peutGenerer = peutGenerer
        self.dossier = dossier
        self.aujourdhui = aujourdhui
    }

    /// Cree le PDF. `false` (avec `erreur`) si la base est inaccessible, si personne n'est connecte ou si l'ecriture echoue.
    @discardableResult
    func creer() -> Bool {
        fichier = nil
        erreur = nil
        guard let source, peutGenerer else { erreur = Self.messageErreur; return false }
        let fin = aujourdhui()
        let debut = kotlin.debut(periode, fin: fin)
        let document = kotlin.document(donnees: source.donnees(du: debut, au: fin), profil: reglages.reglages().profil,
                                       du: debut, au: fin, detail: detail, aujourdhui: fin)
        let pdf = GenerateurPdfRecap().generer(document)
        do {
            // Comme Android : on repart d'un dossier vide pour ne pas accumuler d'anciens recaps.
            try? FileManager.default.removeItem(at: dossier)
            try FileManager.default.createDirectory(at: dossier, withIntermediateDirectories: true)
            let cible = dossier.appending(path: "recap-suivi-\(fin.iso).pdf")
            try pdf.write(to: cible, options: [.atomic, .completeFileProtection])
            fichier = cible
            return true
        } catch {
            erreur = Self.messageErreur
            return false
        }
    }

    /// Efface le PDF temporaire (a la fermeture de l'apercu).
    func effacer() {
        try? FileManager.default.removeItem(at: dossier)
        fichier = nil
    }
}
