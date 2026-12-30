import Foundation

/// Lecture de `toolbox.json` et `plants.json` (`ToolboxFileJsonParser` et `PlantJsonParser`, Android).
/// Tolerant comme Android : une entree sans identifiant ou sans nom (ou avec une categorie de fiche
/// inconnue) est **ignoree** sans faire echouer les autres ; JSON illisible = liste vide ;
/// une categorie de symptome inconnue est simplement retiree de la plante.
enum NaturoJSON {
    static func fiches(_ data: Data?) -> [FicheNaturo] {
        decoder(data, FicheDTO.self).compactMap(\.fiche)
    }

    static func plantes(_ data: Data?) -> [Plante] {
        decoder(data, PlanteDTO.self).compactMap(\.plante)
    }

    private static func decoder<T: Decodable>(_ data: Data?, _ type: T.Type) -> [T] {
        guard let data, let liste = try? JSONDecoder().decode([Tolerant<T>].self, from: data) else { return [] }
        return liste.compactMap(\.valeur)
    }

    /// Une entree qui ne se decode pas (mauvais type) devient `nil` au lieu de faire echouer la liste.
    private struct Tolerant<T: Decodable>: Decodable {
        let valeur: T?
        init(from decoder: Decoder) throws { valeur = try? T(from: decoder) }
    }

    private static func utiles(_ textes: [String]?) -> [String] {
        (textes ?? []).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    private static func plein(_ texte: String?) -> String? {
        guard let texte, !texte.trimmingCharacters(in: .whitespaces).isEmpty else { return nil }
        return texte
    }

    // MARK: - Fiches

    private struct FicheDTO: Decodable {
        let id: String?
        let title: String?
        let category: String?
        let author: AuteurDTO?
        let summary: String?
        let items: [Tolerant<ElementDTO>]?
        let protocols: [Tolerant<ProtocoleDTO>]?
        let precautions: [String]?

        var fiche: FicheNaturo? {
            guard let id = plein(id), let titre = plein(title),
                  let categorie = category.flatMap(CategorieNaturo.init(rawValue:)),
                  let auteur = author?.auteur else { return nil }
            return FicheNaturo(
                id: id, titre: titre, categorie: categorie, auteur: auteur,
                resume: plein(summary) ?? "",
                elements: (items ?? []).compactMap { $0.valeur?.element },
                protocoles: (protocols ?? []).compactMap { $0.valeur?.protocole },
                precautions: utiles(precautions))
        }
    }

    private struct AuteurDTO: Decodable {
        let name: String?
        let role: String?
        var auteur: AuteurNaturo? { plein(name).map { AuteurNaturo(nom: $0, role: plein(role) ?? "") } }
    }

    private struct ElementDTO: Decodable {
        let name: String?
        let latin_name: String?
        let properties: [String]?
        let contraindications: [String]?
        var element: ElementNaturo? {
            plein(name).map {
                ElementNaturo(nom: $0, nomLatin: plein(latin_name), proprietes: utiles(properties),
                              contreIndications: utiles(contraindications))
            }
        }
    }

    private struct ProtocoleDTO: Decodable {
        let indication: String?
        let application_site: String?
        let steps: [String]?
        var protocole: ProtocoleNaturo? {
            plein(indication).map {
                ProtocoleNaturo(indication: $0, zone: plein(application_site) ?? "", etapes: utiles(steps))
            }
        }
    }

    // MARK: - Plantes

    private struct PlanteDTO: Decodable {
        let id: String?
        let name: String?
        let latin_name: String?
        let main_symptom: String?
        let target_symptoms: [String]?
        let parts_used: [String]?
        let properties: [String]?
        let galenic_forms: [String]?
        let max_daily_dose: String?
        let contraindications: [String]?
        let symptom_categories: [String]?

        var plante: Plante? {
            guard let id = plein(id), let nom = plein(name) else { return nil }
            return Plante(
                id: id, nom: nom, nomLatin: plein(latin_name),
                symptomePrincipal: plein(main_symptom) ?? "",
                symptomesCibles: utiles(target_symptoms), partiesUtilisees: utiles(parts_used),
                proprietes: utiles(properties), formesGaleniques: utiles(galenic_forms),
                doseMaxParJour: plein(max_daily_dose), contreIndications: utiles(contraindications),
                categories: Set((symptom_categories ?? []).compactMap(CategorieSymptome.init(rawValue:))))
        }
    }
}
