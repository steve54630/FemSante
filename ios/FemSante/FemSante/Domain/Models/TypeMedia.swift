import Foundation

/// Nature d'un contenu : a regarder ou a ecouter (`MediaType`, Android).
enum TypeMedia: String, Decodable, CaseIterable, Identifiable {
    case video = "VIDEO"
    case audio = "AUDIO"

    var id: String { rawValue }

    /// Libelles du selecteur (`media_videos`, `media_audios`).
    var libelle: String { self == .video ? "Vidéos" : "Audios" }
}
