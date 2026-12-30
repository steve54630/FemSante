import Foundation
import Observation

/// Etat et logique de l'ecran de navigation des recettes (`RecipeBrowseViewModel`, Android).
///
/// Garde l'etat des filtres (categorie, « Ma phase », tags) et recalcule la liste via `FiltreRecettes`.
/// L'acces premium (partage par l'appli) et la phase du cycle sont **injectes** : ils viendront du compte et de l'ecran
/// Calendrier ; d'ici la, l'ecran de demonstration les fixe.
@MainActor @Observable
final class RecettesViewModel {
    private let toutesLesRecettes: [Recette]

    var phaseCourante: PhaseCycle?
    private let acces: AccesContenuSource

    var categorie: CategorieRecette?
    var phaseSeulement = false
    var tagsSelectionnes: Set<String> = []

    init(source: RecettesSource, acces: AccesContenuSource, phase: PhaseCycle? = nil) {
        toutesLesRecettes = source.toutes()
        phaseCourante = phase
        self.acces = acces
    }

    var recettes: [Recette] {
        FiltreRecettes.filtrer(toutesLesRecettes, categorie: categorie, tags: tagsSelectionnes,
                               phaseCourante: phaseCourante, phaseSeulement: phaseDisponible && phaseSeulement)
    }

    /// « Ma phase » n'est proposee que si la phase est exploitable.
    var phaseDisponible: Bool { phaseCourante.libelleRecette != nil }

    /// Compte tous les filtres actifs (categorie + « Ma phase » + tags), comme Android.
    var nombreFiltresActifs: Int {
        tagsSelectionnes.count + (categorie == nil ? 0 : 1) + ((phaseDisponible && phaseSeulement) ? 1 : 0)
    }

    var libelleBoutonFiltres: String {
        nombreFiltresActifs == 0 ? "Filtres" : "Filtres (\(nombreFiltresActifs))"
    }

    /// Nombre de recettes qui resteraient si `tags` etait applique (apercu du bouton « Voir les resultats »).
    func apercu(tags: Set<String>) -> Int {
        FiltreRecettes.filtrer(toutesLesRecettes, categorie: categorie, tags: tags,
                               phaseCourante: phaseCourante, phaseSeulement: phaseDisponible && phaseSeulement).count
    }

    /// Sortie de secours depuis l'etat vide : categorie, « Ma phase » et tags.
    func reinitialiserFiltres() {
        categorie = nil
        phaseSeulement = false
        tagsSelectionnes = []
    }

    /// Une recette premium sans acces mene a l'ecran premium au lieu de la fiche.
    func estVerrouillee(_ recette: Recette) -> Bool { recette.estPremium && !acces.aAcces }
}
