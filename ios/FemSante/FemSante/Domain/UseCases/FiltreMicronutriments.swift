import Foundation

/// Filtrage pur des fiches micronutriments par groupe (`MicronutrientFilter`, Android).
enum FiltreMicronutriments {
    /// Fiches du `groupe` donne, ou toutes si `groupe` est `nil`.
    static func filtrer(_ fiches: [Micronutriment], groupe: GroupeNutriment?) -> [Micronutriment] {
        fiches.filter { groupe == nil || $0.groupe == groupe }
    }

    /// Groupes reellement presents, dans l'ordre de declaration.
    static func groupes(de fiches: [Micronutriment]) -> [GroupeNutriment] {
        Array(Set(fiches.map(\.groupe))).sorted { $0.ordre < $1.ordre }
    }
}
