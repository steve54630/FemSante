import Foundation
import Shared

/// Le resume d'une journee du journal, ligne par ligne (`CalendarUtils.updateDailyView`, Android).
///
/// Principe repris tel quel : **on n'affiche que ce qui est renseigne**. Une ligne vide est omise et la carte
/// « Mesures » disparait sans mesure. Quelques lignes sont toujours la (douleur, moral, activite) comme sur Android.
struct ResumeJour: Equatable {
    struct Section: Equatable {
        let titre: String
        let lignes: [String]
    }
    let sections: [Section]

    init(_ entree: JourneeJournal) {
        var sections = [
            Section(titre: "Corps & douleur", lignes: Self.corps(entree.symptomes)),
            Section(titre: "Moral & sommeil", lignes: Self.moral(entree.psychologique, entree.general)),
            Section(titre: "Mode de vie", lignes: Self.modeDeVie(entree.contexte)),
        ]
        if let mesures = Self.mesures(entree.mesures) { sections.append(Section(titre: "Mesures", lignes: [mesures])) }
        self.sections = sections
    }

    // MARK: - Corps & douleur

    private static func corps(_ s: EtatSymptomes?) -> [String] {
        var lignes = [douleur(s)]
        if s?.nausees == true { lignes.append("Nausées : oui") }
        if let s, let transit = transit(constipation: s.constipation, diarrhee: s.diarrhee, bristol: s.bristol) { lignes.append("Transit : \(transit)") }
        if let notes = nonVide(s?.autres) { lignes.append("Notes : \(notes)") }
        return lignes
    }

    /// Douleur par zone avec intensite, la plus forte en premier (a egalite, l'ordre de saisie) ; a defaut l'ancienne
    /// liste sans intensite.
    private static func douleur(_ s: EtatSymptomes?) -> String {
        if let parZone = s?.douleurParZone, !parZone.isEmpty {
            // `sorted` n'est pas stable : on departage par l'ordre d'origine, comme `sortedByDescending` (stable).
            let triees = parZone.enumerated().sorted { ($0.element.niveau, -$0.offset) > ($1.element.niveau, -$1.offset) }.map(\.element)
            return "Douleur : " + triees.map { "\($0.zone.libelleAffiche) \($0.niveau)" }.joined(separator: " · ")
        }
        if let zones = s?.zones, !zones.isEmpty { return "Douleur : " + zones.map(\.libelleAffiche).joined(separator: ", ") }
        return "Douleur : aucune"
    }

    /// « constipation (type 2 : en forme de saucisse, grumeleuse) » ; le type n'est montre que s'il est coherent
    /// avec la case cochee (`transitText`, Android).
    static func transit(constipation: Bool, diarrhee: Bool, bristol: TypeBristol) -> String? {
        func detail(_ types: [TypeBristol]) -> String {
            guard types.contains(bristol), let libelle = bristol.libelle?.lowercased() else { return "" }
            return " (type \(bristol.numero) : \(libelle))"
        }
        var parties: [String] = []
        if constipation { parties.append("constipation" + detail(TypeBristol.constipation)) }
        if diarrhee { parties.append("diarrhée" + detail(TypeBristol.diarrhee)) }
        return parties.isEmpty ? nil : parties.joined(separator: " · ")
    }

    // MARK: - Moral & sommeil

    private static func moral(_ p: EtatPsychologique?, _ g: EtatGeneral?) -> [String] {
        var lignes = ["Moral : \(p.map { humeur($0.humeur) } ?? "—")"]
        // Journee BONNE : les causes de difficulte n'ont pas lieu d'etre, meme saisies avant un changement de note.
        if let p, p.humeur.name != DayQuality.bonne.name, let causes = causes(p) { lignes.append("Causes : \(causes)") }
        if g?.estFatiguee == true { lignes.append("Fatigue : oui") }
        if let sommeil = sommeil(g) { lignes.append(sommeil) }
        if let gratitude = nonVide(p?.gratitude) { lignes.append("Gratitude : \(gratitude)") }
        return lignes
    }

    private static func humeur(_ h: DayQuality) -> String { capitaliser(h.name.lowercased()) }

    /// Android affiche le nom de l'enum en minuscules puis capitalise : « Colere » (sans accent). Reproduit tel quel.
    private static func causes(_ p: EtatPsychologique) -> String? {
        var elements = p.causes.filter { $0.name != DifficultyCause.autre.name }.map { capitaliser($0.name.lowercased()) }
        if p.causes.contains(where: { $0.name == DifficultyCause.autre.name }), let autres = nonVide(p.autres) { elements.append(autres) }
        return elements.isEmpty ? nil : elements.joined(separator: ", ")
    }

    private static func sommeil(_ g: EtatGeneral?) -> String? {
        guard let coucher = g?.coucherMinutes, let lever = g?.leverMinutes else { return nil }
        var minutes = lever - coucher
        if minutes <= 0 { minutes += 24 * 60 }
        return "Sommeil : \(minutes / 60) h \(String(format: "%02d", minutes % 60)) (\(heure(coucher)) → \(heure(lever)))"
    }

    private static func heure(_ minutes: Int) -> String { String(format: "%02d:%02d", minutes / 60, minutes % 60) }

    // MARK: - Mode de vie

    private static func modeDeVie(_ c: EtatContexte?) -> [String] {
        let activite = c?.activite.map { capitaliser($0.name.lowercased()) } ?? "Repos"
        var lignes = [nonVide(c?.detailActivite).map { "Activité : \(activite) (\($0))" } ?? "Activité : \(activite)"]
        if let c, c.medicamentPris { lignes.append("Traitement : " + (nonVide(c.medicaments).map { "oui (\($0))" } ?? "oui")) }
        if let matin = nonVide(c?.repasMatin) { lignes.append("Matin : \(matin)") }
        if let midi = nonVide(c?.repasMidi) { lignes.append("Midi : \(midi)") }
        if let soir = nonVide(c?.repasSoir) { lignes.append("Soir : \(soir)") }
        return lignes
    }

    // MARK: - Mesures

    private static func mesures(_ m: MesuresCorporelles?) -> String? {
        guard let m else { return nil }
        var parties: [String] = []
        if let v = m.poidsKg { parties.append("Poids \(nombre(v)) kg") }
        if let v = m.tailleCm { parties.append("Taille \(nombre(v)) cm") }
        if let v = m.hanchesCm { parties.append("Hanches \(nombre(v)) cm") }
        if let v = m.cuissesCm { parties.append("Cuisses \(nombre(v)) cm") }
        if let v = m.poitrineCm { parties.append("Poitrine \(nombre(v)) cm") }
        if let v = m.brasCm { parties.append("Bras \(nombre(v)) cm") }
        return parties.isEmpty ? nil : parties.joined(separator: " · ")
    }

    /// « 60 » ou « 60.5 » : sans decimale inutile, avec le point d'Android (`Double.toString`).
    private static func nombre(_ v: Double) -> String { v.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(v)) : String(v) }

    // MARK: - Outils

    private static func nonVide(_ texte: String?) -> String? {
        guard let texte, !texte.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return nil }
        return texte
    }

    private static func capitaliser(_ texte: String) -> String { texte.prefix(1).uppercased() + texte.dropFirst() }
}

private extension PainZone {
    /// Libelle francais ; si Android ajoute une zone, on affiche son nom en attendant (un test le signale).
    var libelleAffiche: String { libelle ?? name.prefix(1).uppercased() + name.dropFirst().lowercased() }
}
