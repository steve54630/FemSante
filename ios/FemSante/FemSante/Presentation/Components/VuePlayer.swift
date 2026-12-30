import AVKit
import SwiftUI

/// Lecteur video systeme (`PlayerView`, Android) : commandes, plein ecran, AirPlay et image dans
/// l'image sont fournis par iOS. Signale a `LecteurMedia` quand le plein ecran commence et finit.
struct VuePlayer: UIViewControllerRepresentable {
    let lecteur: LecteurMedia

    func makeCoordinator() -> Coordinateur { Coordinateur(lecteur: lecteur) }

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controleur = AVPlayerViewController()
        controleur.player = lecteur.player
        controleur.allowsPictureInPicturePlayback = true
        controleur.delegate = context.coordinator
        return controleur
    }

    func updateUIViewController(_ controleur: AVPlayerViewController, context: Context) {
        if controleur.player !== lecteur.player { controleur.player = lecteur.player }
    }

    final class Coordinateur: NSObject, AVPlayerViewControllerDelegate {
        let lecteur: LecteurMedia
        init(lecteur: LecteurMedia) { self.lecteur = lecteur }

        func playerViewController(_ controleur: AVPlayerViewController,
                                  willBeginFullScreenPresentationWithAnimationCoordinator coordinateur: UIViewControllerTransitionCoordinator) {
            lecteur.pleinEcran = true
        }

        func playerViewController(_ controleur: AVPlayerViewController,
                                  willEndFullScreenPresentationWithAnimationCoordinator coordinateur: UIViewControllerTransitionCoordinator) {
            // La lecture continue en sortant du plein ecran (le systeme la met parfois en pause).
            let enLecture = lecteur.enLecture
            coordinateur.animate(alongsideTransition: nil) { [lecteur] _ in
                lecteur.pleinEcran = false
                if enLecture { lecteur.player.play() }
            }
        }
    }
}
