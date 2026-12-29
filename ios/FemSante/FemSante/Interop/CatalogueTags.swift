import Foundation
import Shared

/// Catalogue attendu par `RecommendationEngine` : contenu -> ensemble de tags journal.
/// (`Map<ContentRef, Set<JournalTag>>` en Kotlin ; les tags sont des objets Kotlin, d'ou `AnyHashable`.)
typealias CatalogueKotlin = [ContentRef: Set<AnyHashable>]

enum ErreurCatalogue: Error, Equatable {
    /// Le JSON n'est pas une liste valide.
    case jsonIllisible
    /// Une valeur d'enum n'existe pas (ex. zone "GENOU"). Meme comportement que `valueOf` cote Android.
    case valeurInconnue(champ: String, valeur: String)
}

/// Decodeur de la table contenu <-> tags (`content_tags.json`).
///
/// Equivalent iOS de `ContentTagJsonParser` (Android) et **doit se comporter pareil** :
/// - une valeur d'enum inconnue dans `zones`, `causes`, `qualities`, `activities` ou `type`
///   est une erreur (Android : `valueOf` leve une exception) ;
/// - un drapeau inconnu dans `flags` est ignore en silence ;
/// - un contenu sans tag reste dans le catalogue, avec un ensemble vide ;
/// - si un meme contenu apparait deux fois, la derniere ligne l'emporte (`associate`) ;
/// - un JSON vide donne un catalogue vide.
enum CatalogueTags {

    static func decoder(_ data: Data) throws -> CatalogueKotlin {
        if data.allSatisfy({ $0 == 0x20 || $0 == 0x0A || $0 == 0x0D || $0 == 0x09 }) { return [:] }

        let lignes: [LigneTag]
        do {
            lignes = try JSONDecoder().decode([LigneTag].self, from: data)
        } catch {
            throw ErreurCatalogue.jsonIllisible
        }

        var catalogue: CatalogueKotlin = [:]
        for ligne in lignes {
            let (contenu, tags) = try ligne.versKotlin()
            catalogue[contenu] = tags
        }
        return catalogue
    }

    /// Repli « le squelette tourne sans donnees » : jamais d'erreur, catalogue vide si le JSON est absent ou invalide.
    static func decoderOuVide(_ data: Data?) -> CatalogueKotlin {
        guard let data else { return [:] }
        return (try? decoder(data)) ?? [:]
    }

    /// Une ligne du JSON (tableaux de chaines, tous optionnels comme dans le DTO Android).
    private struct LigneTag: Decodable {
        let type: String?
        let id: String?
        let zones: [String]?
        let causes: [String]?
        let qualities: [String]?
        let activities: [String]?
        let flags: [String]?

        func versKotlin() throws -> (ContentRef, Set<AnyHashable>) {
            let nomType = type ?? ""
            guard let typeContenu = KotlinEnums.typeContenu(nomType) else {
                throw ErreurCatalogue.valeurInconnue(champ: "type", valeur: nomType)
            }
            let contenu = ContentRef(type: typeContenu, id: id ?? "")

            var tags = Set<AnyHashable>()
            func ajouter(_ tag: any JournalTag) { tags.insert(tag as! NSObject) }

            for nom in zones ?? [] {
                guard let zone = KotlinEnums.zone(nom) else { throw ErreurCatalogue.valeurInconnue(champ: "zones", valeur: nom) }
                ajouter(JournalTagZone(zone: zone))
            }
            for nom in causes ?? [] {
                guard let cause = KotlinEnums.cause(nom) else { throw ErreurCatalogue.valeurInconnue(champ: "causes", valeur: nom) }
                ajouter(JournalTagCause(cause: cause))
            }
            for nom in qualities ?? [] {
                guard let qualite = KotlinEnums.qualite(nom) else { throw ErreurCatalogue.valeurInconnue(champ: "qualities", valeur: nom) }
                ajouter(JournalTagQuality(quality: qualite))
            }
            for nom in activities ?? [] {
                guard let activite = KotlinEnums.activite(nom) else { throw ErreurCatalogue.valeurInconnue(champ: "activities", valeur: nom) }
                ajouter(JournalTagActivity(activity: activite))
            }
            for drapeau in flags ?? [] {
                switch drapeau {
                case "DIGESTIF": ajouter(JournalTagDigestif.shared)
                case "EMOTIONNELLEMENT_DIFFICILE": ajouter(JournalTagEmotionallementDifficile.shared)
                case "SOS": ajouter(JournalTagSos.shared)
                default: break // drapeau inconnu : ignore, comme cote Android
                }
            }
            return (contenu, tags)
        }
    }
}
