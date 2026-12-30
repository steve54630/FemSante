import Foundation
import AVFoundation

/// Message lisible quand le lecteur n'arrive pas a lire un flux. La cause est deduite de l'erreur
/// du systeme et du code HTTP du dernier acces refuse, pour dire quoi verifier (reseau, droits du
/// lien, format ffmpeg) plutot que « erreur ».
enum MessageLecture {
    static func pour(domaine: String, code: Int, statutHTTP: Int? = nil) -> String {
        if let statutHTTP {
            switch statutHTTP {
            case 401, 403: return "Le serveur a refusé l'accès au flux (lien expiré ou non autorisé). Réessaie dans un instant."
            case 404: return "Le fichier de ce contenu est introuvable sur le serveur."
            default: break
            }
        }
        if domaine == NSURLErrorDomain {
            switch code {
            case NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost, NSURLErrorDataNotAllowed,
                 NSURLErrorTimedOut, NSURLErrorCannotConnectToHost, NSURLErrorCannotFindHost:
                return "La connexion est interrompue. Vérifie ton réseau et réessaie."
            case NSURLErrorAppTransportSecurityRequiresSecureConnection:
                return "Le lien de lecture n'est pas sécurisé (https requis)."
            case NSURLErrorSecureConnectionFailed, NSURLErrorServerCertificateUntrusted,
                 NSURLErrorServerCertificateHasBadDate, NSURLErrorServerCertificateHasUnknownRoot:
                return "La connexion sécurisée avec le serveur a échoué."
            default: break
            }
        }
        if domaine == AVFoundationErrorDomain {
            let formats: Set<Int> = [AVError.Code.fileFormatNotRecognized.rawValue, AVError.Code.failedToParse.rawValue,
                                     AVError.Code.decoderNotFound.rawValue, AVError.Code.decodeFailed.rawValue,
                                     AVError.Code.formatUnsupported.rawValue]
            if formats.contains(code) {
                return "Ce format vidéo n'est pas pris en charge sur iPhone (il faut du H.264 et de l'AAC)."
            }
        }
        return "Impossible de lire ce contenu pour le moment. Réessaie dans un instant."
    }
}
