import SwiftUI

/// Ecran Recettes branche sur les vraies donnees, avec navigation vers la fiche.
/// La phase vient du suivi de cycle (calcul Kotlin partage) ; elle est « inconnue » tant qu'aucune regle n'est
/// saisie (l'ecran Calendrier arrive). En DEBUG, un menu permet de la forcer.
struct RecettesEcran: View {
    @State private var viewModel: RecettesViewModel
    @State private var recetteOuverte: Recette?
    @State private var premiumAffiche = false

    /// - Parameter phase: la phase du cycle du jour (calcul partage avec Android), `nil` si aucune a proposer.
    init(acces: AccesContenuSource, phase: PhaseCycle? = nil) {
        _viewModel = State(initialValue: RecettesViewModel(source: RecettesRepository.partage, acces: acces, phase: phase))
    }

    var body: some View {
        RecettesView(viewModel: viewModel) { recette in
            if viewModel.estVerrouillee(recette) { premiumAffiche = true } else { recetteOuverte = recette }
        }
        .navigationDestination(item: $recetteOuverte) { RecetteDetailView(recette: $0) }
        .sheet(isPresented: $premiumAffiche) { PremiumEcran() }
        #if DEBUG
        .toolbar { ToolbarItem(placement: .topBarTrailing) { menuDemo } }
        #endif
    }

    #if DEBUG
    private var menuDemo: some View {
        Menu("Démo") {
            ToggleAccesDemo()
            Picker("Phase", selection: $viewModel.phaseCourante) {
                Text("Inconnue").tag(PhaseCycle?.none)
                Text("Menstruelle").tag(PhaseCycle?.some(.menstruelle))
                Text("Folliculaire").tag(PhaseCycle?.some(.folliculaire))
                Text("Ovulation").tag(PhaseCycle?.some(.ovulation))
                Text("Lutéale").tag(PhaseCycle?.some(.luteale))
            }
        }
    }
    #endif
}
