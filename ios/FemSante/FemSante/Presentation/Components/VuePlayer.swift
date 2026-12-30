import AVKit
import SwiftUI

/// Lecteur video systeme (`PlayerView`, Android) : commandes, plein ecran, AirPlay et image dans
/// l'image sont fournis par iOS.
struct VuePlayer: UIViewControllerRepresentable {
    let player: AVPlayer

    func makeUIViewController(context: Context) -> AVPlayerViewController {
        let controleur = AVPlayerViewController()
        controleur.player = player
        controleur.allowsPictureInPicturePlayback = true
        return controleur
    }

    func updateUIViewController(_ controleur: AVPlayerViewController, context: Context) {
        if controleur.player !== player { controleur.player = player }
    }
}
