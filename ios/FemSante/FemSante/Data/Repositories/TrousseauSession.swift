import Foundation
import Security

/// Garde la session (jeton + compte) dans le Trousseau iOS : chiffre par le systeme, jamais dans
/// `UserDefaults`. `ThisDeviceOnly` : pas de synchronisation iCloud ni de transfert vers un autre appareil.
struct TrousseauSession: StockageSession {
    let service: String
    private let compte = "session"

    /// Sous XCTest, un service isole par defaut : un test ne peut pas effacer la vraie session (`EnvironnementApp`).
    init(service: String = EnvironnementApp.nomIsole("fr.femsante.app.session")) { self.service = service }

    private var requeteBase: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: compte]
    }

    func lire() -> SessionUtilisateur? {
        var requete = requeteBase
        requete[kSecReturnData as String] = true
        requete[kSecMatchLimit as String] = kSecMatchLimitOne
        var resultat: CFTypeRef?
        guard SecItemCopyMatching(requete as CFDictionary, &resultat) == errSecSuccess,
              let data = resultat as? Data else { return nil }
        return try? JSONDecoder().decode(SessionUtilisateur.self, from: data)
    }

    func ecrire(_ session: SessionUtilisateur) {
        guard let data = try? JSONEncoder().encode(session) else { return }
        effacer()
        var requete = requeteBase
        requete[kSecValueData as String] = data
        requete[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(requete as CFDictionary, nil)
    }

    func effacer() { SecItemDelete(requeteBase as CFDictionary) }
}
