import Foundation

/// Lecture de la reponse de `POST /user/connect` et des erreurs de l'API (`UserManager` et
/// `serverErrorMessage`, Android).
enum ConnexionJSON {
    /// - Throws: `ErreurConnexion` si la reponse est un refus ou n'a pas la forme attendue.
    static func decoder(_ data: Data, email: String) throws -> SessionUtilisateur {
        guard let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else {
            throw ErreurConnexion(message: "Format de réponse invalide")
        }
        guard booleen(json["success"]) == true else {
            throw ErreurConnexion(message: (json["error"] as? String).flatMap(nonVide) ?? "Erreur serveur")
        }
        // Sans jeton, aucune lecture video/audio ne serait possible : on refuse plutot que de
        // connecter a moitie (Android se contente d'un avertissement).
        guard let jeton = (json["token"] as? String).flatMap(nonVide) else {
            throw ErreurConnexion(message: "Réponse de connexion incomplète")
        }
        return SessionUtilisateur(
            jeton: jeton,
            compte: CompteUtilisateur(email: email, aAccesContenu: booleen(json["acces"]) ?? false,
                                      aVie: booleen(json["A vie"]) ?? false))
    }

    /// Message d'une reponse d'erreur HTTP. Trois formes : `{"error": "..."}`, validation Laravel
    /// `{"errors": {"champ": ["..."]}}` (422) et la limite de tentatives (429).
    static func messageErreur(statut: Int?, data: Data?) -> String? {
        if statut == 429 { return "Trop de tentatives, réessayez dans une minute" }
        guard let data, let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return nil }
        if let erreur = (json["error"] as? String).flatMap(nonVide) { return erreur }
        let erreurs = json["errors"] as? [String: Any]
        return (erreurs?.values.first as? [String])?.first
    }

    /// Lecture tolerante au type : booleen, 1/0 ou « 1 »/« true » (`optBooleanFlexible`, Android).
    static func booleen(_ valeur: Any?) -> Bool? {
        switch valeur {
        case let b as Bool: return b
        case let n as NSNumber: return n.intValue != 0
        case let s as String: return ["1", "true"].contains(s.lowercased()) ? true : (["0", "false"].contains(s.lowercased()) ? false : nil)
        default: return nil
        }
    }

    private static func nonVide(_ texte: String) -> String? {
        texte.trimmingCharacters(in: .whitespaces).isEmpty ? nil : texte
    }
}
