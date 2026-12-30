import Observation
import UIKit

/// Indique si l'ecran est en cours d'enregistrement ou de recopie (AirPlay, QuickTime).
///
/// iOS ne permet **pas** d'empecher une capture d'ecran fixe (contrairement a `FLAG_SECURE` sur
/// Android) : on peut seulement detecter l'enregistrement et masquer le contenu pendant sa duree.
@MainActor @Observable
final class EtatEnregistrementEcran {
    private(set) var estEnregistre: Bool

    init() {
        estEnregistre = Self.ecran?.isCaptured ?? false
        NotificationCenter.default.addObserver(
            forName: UIScreen.capturedDidChangeNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.estEnregistre = Self.ecran?.isCaptured ?? false }
        }
    }

    private static var ecran: UIScreen? {
        (UIApplication.shared.connectedScenes.first { $0 is UIWindowScene } as? UIWindowScene)?.screen
    }
}
