import Foundation

/// Entree du guide FODMAP (`FodmapFood`, Android) : classement d'un aliment, sa portion-limite et des
/// remarques pratiques. `portion` reste un texte (« Libre », « 10-15 grains », « 1/8e »...) : on
/// preserve la nuance plutot que d'inventer une precision inexistante.
struct AlimentFodmap: Equatable, Identifiable {
    let id: String
    let nom: String
    let categorie: CategorieFodmap
    let statut: StatutFodmap
    let portion: String
    let remarques: String
}
