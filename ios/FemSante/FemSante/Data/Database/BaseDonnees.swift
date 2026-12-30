import Foundation
import Security
import os

/// Cle de chiffrement de la base : 32 octets aleatoires, gardes dans le Trousseau.
/// `ThisDeviceOnly` : ni synchronisee par iCloud, ni transferee vers un autre appareil.
struct TrousseauCleBase {
    let service: String
    private let compte = "cle"

    /// `service` ne change qu'en test. Par defaut : le vrai service dans l'appli, un service isole sous XCTest
    /// (voir `EnvironnementApp`), pour ne jamais toucher a la vraie cle depuis un test.
    init(service: String = EnvironnementApp.nomIsole("fr.femsante.app.base")) { self.service = service }

    private var requeteBase: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: compte]
    }

    func lire() -> Data? {
        var requete = requeteBase
        requete[kSecReturnData as String] = true
        requete[kSecMatchLimit as String] = kSecMatchLimitOne
        var resultat: CFTypeRef?
        guard SecItemCopyMatching(requete as CFDictionary, &resultat) == errSecSuccess else { return nil }
        return resultat as? Data
    }

    /// La cle existante, ou une nouvelle si c'est le premier lancement. `creee` dit laquelle des deux.
    func obtenir() throws -> (cle: Data, creee: Bool) {
        if let cle = lire(), cle.count == 32 { return (cle, false) }
        var octets = [UInt8](repeating: 0, count: 32)
        guard SecRandomCopyBytes(kSecRandomDefault, octets.count, &octets) == errSecSuccess else { throw ErreurBase.ouverture("cle aleatoire") }
        let cle = Data(octets)
        SecItemDelete(requeteBase as CFDictionary)
        var requete = requeteBase
        requete[kSecValueData as String] = cle
        // La base reste lisible en arriere-plan apres le 1er deverrouillage (rappels, widgets a venir).
        requete[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        guard SecItemAdd(requete as CFDictionary, nil) == errSecSuccess else { throw ErreurBase.ouverture("trousseau") }
        return (cle, true)
    }

    func effacer() { SecItemDelete(requeteBase as CFDictionary) }
}

/// Ouvre la base de l'application : chiffree, hors des sauvegardes iCloud, protegee par le verrouillage
/// de l'appareil. Equivalent de `DatabaseProvider` (Android).
enum BaseDonnees {
    private static let journal = Logger(subsystem: "fr.femsante.app", category: "base")

    struct Ouverture {
        let base: BaseChiffree
        /// La base precedente etait illisible (cle perdue : reinstallation, restauration sur un autre
        /// appareil). Elle est mise de cote, une base neuve la remplace : l'ecran doit le dire.
        let reinitialisee: Bool
    }

    static func dossier() throws -> URL {
        var url = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask, appropriateFor: nil, create: true)
        url.append(path: EnvironnementApp.nomIsole("FemSante"), directoryHint: .isDirectory)
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true,
                                                attributes: [.protectionKey: FileProtectionType.completeUntilFirstUserAuthentication])
        // Android a `allowBackup=false` : les donnees de sante ne partent pas dans iCloud.
        var valeurs = URLResourceValues()
        valeurs.isExcludedFromBackup = true
        try url.setResourceValues(valeurs)
        return url
    }

    static func ouvrir(dossier: URL, cle: TrousseauCleBase = TrousseauCleBase()) throws -> Ouverture {
        let fichier = dossier.appending(path: "femsante.db").path
        let (octets, creee) = try cle.obtenir()
        var reinitialisee = false

        if creee, FileManager.default.fileExists(atPath: fichier) {
            // Une base sans sa cle ne peut plus etre lue : on la met de cote plutot que de la detruire.
            try mettreDeCote(fichier)
            reinitialisee = true
        }
        do {
            return Ouverture(base: try ouvrirEtMigrer(fichier, octets), reinitialisee: reinitialisee)
        } catch ErreurBase.cleInvalide {
            try mettreDeCote(fichier)
            return Ouverture(base: try ouvrirEtMigrer(fichier, octets), reinitialisee: true)
        }
    }

    static func ouvrirEtMigrer(_ chemin: String, _ cle: Data) throws -> BaseChiffree {
        let base = try BaseChiffree(chemin: chemin, cle: cle)
        try MigrationsBase.appliquer(sur: base)
        return base
    }

    /// Suppression de compte : fichier de la base **et** cle. Sans la cle, toute copie residuelle est illisible.
    static func effacerTout(dossier: URL, cle: TrousseauCleBase = TrousseauCleBase()) {
        let fichiers = (try? FileManager.default.contentsOfDirectory(atPath: dossier.path)) ?? []
        for nom in fichiers where nom.hasPrefix("femsante.db") { // base, -wal, -shm, et copies « .illisible »
            try? FileManager.default.removeItem(at: dossier.appending(path: nom))
        }
        cle.effacer()
    }

    private static func mettreDeCote(_ fichier: String) throws {
        let horodatage = Int(Date().timeIntervalSince1970)
        journal.error("base illisible mise de cote")
        for suffixe in ["", "-wal", "-shm", "-journal"] where FileManager.default.fileExists(atPath: fichier + suffixe) {
            try FileManager.default.moveItem(atPath: fichier + suffixe, toPath: fichier + ".illisible-\(horodatage)" + suffixe)
        }
    }
}
