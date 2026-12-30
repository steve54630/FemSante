import Foundation

/// Fiche documentaire PDF de l'ecran « Ressources » (`ResourceDocument`, Android) : intolerances,
/// sensibilites alimentaires. `id` identifie la fiche, `pdf` est le fichier reellement ouvert.
struct DocumentRessource: Equatable, Hashable, Identifiable {
    let id: String
    let pdf: String
    let titre: String
}
