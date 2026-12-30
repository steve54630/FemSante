import Shared

/// Un contenu recommande. Equivalent iOS de `Recommendation` (module `:shared`).
struct Recommandation: Equatable, Identifiable {
    let type: TypeContenu
    /// Identifiant du contenu tel qu'utilise par le catalogue (nom de fichier PDF, titre, id de fiche outil...).
    let id: String
    /// Score de pertinence calcule par le moteur (tags communs, zones ponderees par l'intensite).
    let score: Int
}
