import Shared

/// Retrouve une valeur d'enum Kotlin a partir de son nom (ex. "ABDOMEN", "HAUT_DOS").
///
/// Equivalent Android : `PainZone.valueOf("ABDOMEN")`. Swift n'expose pas `valueOf` : les valeurs
/// sont des proprietes statiques en camelCase (`PainZone.hautDos`), mais chaque valeur garde son
/// nom Kotlin d'origine dans `name`, que l'on compare ici.
enum KotlinEnums {
    /// - Returns: la valeur dont `name` correspond exactement, ou `nil` si le nom est inconnu.
    static func valeur<T>(nom: String, parmi valeurs: [T], nomDe: (T) -> String) -> T? {
        valeurs.first { nomDe($0) == nom }
    }

    static func zone(_ nom: String) -> PainZone? {
        valeur(nom: nom, parmi: PainZone.entries, nomDe: { $0.name })
    }

    static func cause(_ nom: String) -> DifficultyCause? {
        valeur(nom: nom, parmi: DifficultyCause.entries, nomDe: { $0.name })
    }

    static func qualite(_ nom: String) -> DayQuality? {
        valeur(nom: nom, parmi: DayQuality.entries, nomDe: { $0.name })
    }

    static func activite(_ nom: String) -> PhysicalActivity? {
        valeur(nom: nom, parmi: PhysicalActivity.entries, nomDe: { $0.name })
    }

    static func typeContenu(_ nom: String) -> ContentType? {
        valeur(nom: nom, parmi: ContentType.entries, nomDe: { $0.name })
    }
}
