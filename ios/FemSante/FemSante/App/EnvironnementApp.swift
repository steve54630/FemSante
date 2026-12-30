import Foundation

/// Isolation des tests : sous XCTest, tout ce qui touche a l'**etat reel** de l'appli (Trousseau, fichiers,
/// preferences) est redirige vers un espace separe.
///
/// Pourquoi : les tests tournent *dans* l'appli, sur le meme simulateur que celui qu'on utilise a la main. Un test
/// qui utiliserait par megarde un point d'acces par defaut (ex. `TrousseauCleBase()`) effacerait la vraie cle de
/// chiffrement ou la vraie session. Cela est deja arrive : la base de l'utilisateur devenait illisible a chaque ⌘U.
/// Avec ce garde-fou, une telle erreur ne peut plus atteindre les donnees reelles.
///
/// Les tests restent tenus d'avoir leur propre scenario (dossier et service uniques, nettoyes a la fin) ; ceci est
/// la ceinture, pas les bretelles.
enum EnvironnementApp {
    static let sousTest: Bool = {
        let env = ProcessInfo.processInfo.environment
        return env["XCTestConfigurationFilePath"] != nil || env["XCTestBundlePath"] != nil
            || env["XCTestSessionIdentifier"] != nil || NSClassFromString("XCTestCase") != nil
    }()

    private static let suffixeTest = ".tests"

    /// Nom d'un service de Trousseau ou d'un dossier : inchange dans l'appli, suffixe sous test.
    static func nomIsole(_ nom: String) -> String { sousTest ? nom + suffixeTest : nom }

    /// Preferences : `UserDefaults.standard` dans l'appli, une suite dediee sous test.
    static var preferences: UserDefaults {
        sousTest ? (UserDefaults(suiteName: "fr.femsante.app" + suffixeTest) ?? .standard) : .standard
    }
}
