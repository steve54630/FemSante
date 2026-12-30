import Foundation
import Shared

/// Formats de la saisie (`MeasuresFragment` et `PsychologicalFragment`, Android), purs et testables.
enum FormatsSaisie {
    /// « 60,5 » ou « 60.5 » -> 60.5 ; vide ou illisible -> `nil` (`parse`, Android).
    static func decimal(_ texte: String) -> Double? {
        Double(texte.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "."))
    }

    /// 60.0 -> « 60 », 60.5 -> « 60.5 » (`format`, Android : point decimal, entier sans decimale).
    static func texteDecimal(_ valeur: Double?) -> String {
        guard let valeur else { return "" }
        return valeur.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(valeur)) : String(valeur)
    }

    /// 1380 -> « 23:00 ».
    static func heure(_ minutes: Int) -> String { String(format: "%02d:%02d", minutes / 60, minutes % 60) }

    /// « 8 h 00 » ; le passage de minuit est gere, et un coucher egal au reveil donne 24 h (comme Android).
    static func duree(coucher: Int, lever: Int) -> String {
        var minutes = lever - coucher
        if minutes <= 0 { minutes += 24 * 60 }
        return "\(minutes / 60) h \(String(format: "%02d", minutes % 60))"
    }
}

/// Libelles des puces de saisie. Android affiche ici le nom brut de l'enum (« BONNE », « COLERE ») : on affiche un
/// vrai libelle francais, avec l'accent.
extension DayQuality {
    var libelleSaisie: String {
        switch name {
        case "BONNE": "Bonne"
        case "MOYENNE": "Moyenne"
        default: "Mauvaise"
        }
    }
}

extension DifficultyCause {
    var libelleSaisie: String {
        switch name {
        case "COLERE": "Colère"
        case "STRESS": "Stress"
        case "TRISTESSE": "Tristesse"
        default: "Autre"
        }
    }
}

extension PhysicalActivity {
    var libelleSaisie: String {
        switch name {
        case "REPOS": "Repos"
        case "MARCHE": "Marche"
        default: "Sport"
        }
    }
}
