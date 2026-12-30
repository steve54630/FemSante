import AVFoundation
import MediaPlayer
import Observation
import os

/// Lecteur HLS partage par la video et l'audio (`ExoPlayer`, Android) : `AVPlayer` lit le `.m3u8` et
/// telecharge les segments ffmpeg tout seul. Expose l'etat utile aux ecrans (lecture, temps, ratio,
/// erreur lisible).
@MainActor @Observable
final class LecteurMedia {
    let player = AVPlayer()
    private(set) var erreur: String?
    /// Largeur / hauteur reelles de la video, connues au premier rendu (cadre sans bandes noires).
    private(set) var ratio: CGFloat?
    private(set) var enLecture = false
    /// Vrai pendant que le lecteur systeme est en plein ecran : il se presente par-dessus notre vue,
    /// qui recoit alors un `onDisappear` qu'il ne faut surtout pas prendre pour une sortie de l'ecran.
    var pleinEcran = false
    private(set) var temps: Double = 0
    private(set) var duree: Double = 0

    private var observations: [NSKeyValueObservation] = []
    private var observateurTemps: Any?
    private var notifications: [NSObjectProtocol] = []
    private let journal = Logger(subsystem: "fr.femsante.app", category: "lecture")

    /// Charge le flux et demarre. `ecranVerrouille` : titre et commandes sur l'ecran verrouille (audio).
    func lire(_ url: URL, titre: String, ecranVerrouille: Bool) {
        arreter()
        erreur = nil
        // Le son passe meme si l'iPhone est en mode silencieux ; la lecture continue en arriere-plan
        // grace au mode d'arriere-plan « audio » du projet.
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: ecranVerrouille ? .spokenAudio : .moviePlayback)
        try? session.setActive(true)

        let item = AVPlayerItem(url: url)
        observations = [
            item.observe(\.status) { [weak self] item, _ in
                Task { @MainActor in self?.statutChange(item) }
            },
            item.observe(\.presentationSize) { [weak self] item, _ in
                Task { @MainActor in
                    let t = item.presentationSize
                    if t.width > 0, t.height > 0 { self?.ratio = t.width / t.height }
                }
            },
            item.observe(\.duration) { [weak self] item, _ in
                Task { @MainActor in
                    let d = item.duration.seconds
                    if d.isFinite { self?.duree = d }
                }
            },
            player.observe(\.timeControlStatus) { [weak self] lecteur, _ in
                Task { @MainActor in self?.enLecture = lecteur.timeControlStatus == .playing }
            },
        ]
        observateurTemps = player.addPeriodicTimeObserver(forInterval: CMTime(seconds: 0.5, preferredTimescale: 600),
                                                          queue: .main) { [weak self] t in
            Task { @MainActor in if t.seconds.isFinite { self?.temps = t.seconds } }
        }
        let centre = NotificationCenter.default
        notifications = [
            centre.addObserver(forName: AVPlayerItem.failedToPlayToEndTimeNotification, object: item, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.signaler(item) }
            },
            centre.addObserver(forName: AVPlayerItem.didPlayToEndTimeNotification, object: item, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.player.seek(to: .zero); self?.player.pause() }
            },
        ]
        #if DEBUG
        // `-sansSon YES` : essais sur le simulateur sans bruit.
        player.isMuted = UserDefaults.standard.bool(forKey: "sansSon")
        #endif
        player.replaceCurrentItem(with: item)
        player.play()
        if ecranVerrouille { configurerEcranVerrouille(titre: titre) }
    }

    func basculer() { enLecture ? player.pause() : player.play() }
    func pause() { player.pause() }

    func aller(a secondes: Double) {
        player.seek(to: CMTime(seconds: max(0, min(secondes, duree > 0 ? duree : secondes)), preferredTimescale: 600))
    }

    func sauter(de secondes: Double) { aller(a: temps + secondes) }

    /// Libere le lecteur en quittant l'ecran.
    func arreter() {
        player.pause()
        if let observateurTemps { player.removeTimeObserver(observateurTemps) }
        observateurTemps = nil
        observations = []
        notifications.forEach(NotificationCenter.default.removeObserver)
        notifications = []
        player.replaceCurrentItem(with: nil)
        enLecture = false; temps = 0; duree = 0
        let commandes = MPRemoteCommandCenter.shared()
        commandes.playCommand.removeTarget(nil); commandes.pauseCommand.removeTarget(nil)
        commandes.skipForwardCommand.removeTarget(nil); commandes.skipBackwardCommand.removeTarget(nil)
        MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
    }

    // MARK: - Erreurs

    private func statutChange(_ item: AVPlayerItem) {
        if item.status == .failed { signaler(item) }
    }

    private func signaler(_ item: AVPlayerItem) {
        let nsErreur = item.error as NSError?
        let evenement = item.errorLog()?.events.last
        let http = evenement.map(\.errorStatusCode).flatMap { $0 > 0 ? $0 : nil }
        // Le journal garde le detail technique, sans l'URL (elle porte la signature du lien).
        journal.error("Lecture impossible : domaine=\(nsErreur?.domain ?? "?", privacy: .public) code=\(nsErreur?.code ?? 0) http=\(http ?? 0)")
        var message = MessageLecture.pour(domaine: nsErreur?.domain ?? "", code: nsErreur?.code ?? 0, statutHTTP: http)
        #if DEBUG
        message += "\n[détail] \(nsErreur?.domain ?? "?") \(nsErreur?.code ?? 0), HTTP \(http ?? 0)"
        #endif
        erreur = message
        player.pause()
    }

    // MARK: - Ecran verrouille

    private func configurerEcranVerrouille(titre: String) {
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [MPMediaItemPropertyTitle: titre]
        let commandes = MPRemoteCommandCenter.shared()
        commandes.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.player.play() }
            return .success
        }
        commandes.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.player.pause() }
            return .success
        }
        commandes.skipForwardCommand.preferredIntervals = [15]
        commandes.skipBackwardCommand.preferredIntervals = [15]
        commandes.skipForwardCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.sauter(de: 15) }
            return .success
        }
        commandes.skipBackwardCommand.addTarget { [weak self] _ in
            Task { @MainActor in self?.sauter(de: -15) }
            return .success
        }
    }
}
