#if DEBUG
import Foundation

/// Flux HLS public d'Apple (avec video et audio), pour verifier les lecteurs sans compte ni serveur :
/// lancer avec `-fluxDemo YES`. Aucune donnee de l'utilisatrice n'est envoyee.
struct FluxDemo: ServiceFlux {
    func urlDeLecture(titre: String, jeton: String?) async throws -> URL {
        URL(string: "https://devstreaming-cdn.apple.com/videos/streaming/examples/bipbop_16x9/bipbop_16x9_variant.m3u8")!
    }
}
#endif
