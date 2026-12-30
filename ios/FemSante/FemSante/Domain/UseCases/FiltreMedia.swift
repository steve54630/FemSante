import Foundation

/// Filtrage pur des contenus (`MediaFilter`, Android) : d'abord par type (Videos / Audios), puis par theme.
enum FiltreMedia {
    /// Contenus du type donne, eventuellement restreints a un theme (`nil` = tous).
    static func filtrer(_ contenus: [ContenuMedia], type: TypeMedia, categorie: CategorieMedia?) -> [ContenuMedia] {
        contenus.filter { $0.type == type && (categorie == nil || $0.categorie == categorie) }
    }

    /// Themes reellement presents pour un type, dans l'ordre d'affichage (puces utiles seulement).
    static func categories(de contenus: [ContenuMedia], type: TypeMedia) -> [CategorieMedia] {
        Array(Set(contenus.filter { $0.type == type }.map(\.categorie))).sorted { $0.ordre < $1.ordre }
    }

    /// Types presents dans la liste : le selecteur Videos / Audios n'a de sens que s'il y en a deux.
    static func types(de contenus: [ContenuMedia]) -> [TypeMedia] {
        TypeMedia.allCases.filter { type in contenus.contains { $0.type == type } }
    }
}
