import SwiftUI

/// Ecran « Ma liste » branche sur la liste de courses partagee de l'appli.
struct ListeCoursesEcran: View {
    @State private var viewModel: ListeCoursesViewModel
    let onParcourirRecettes: () -> Void

    init(liste: ListeCoursesSource, recettes: RecettesSource, onParcourirRecettes: @escaping () -> Void) {
        _viewModel = State(initialValue: ListeCoursesViewModel(liste: liste, recettes: recettes))
        self.onParcourirRecettes = onParcourirRecettes
    }

    var body: some View {
        ListeCoursesView(viewModel: viewModel, onParcourirRecettes: onParcourirRecettes)
    }
}
