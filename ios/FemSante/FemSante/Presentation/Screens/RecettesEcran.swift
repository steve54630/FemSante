import SwiftUI

/// Ecran Recettes branche sur les vraies donnees, avec navigation vers la fiche.
/// En DEBUG, un menu permet de fixer l'acces premium et la phase du cycle (les vraies sources
/// arriveront avec le compte et l'ecran Calendrier).
struct RecettesEcran: View {
    @State private var viewModel: RecettesViewModel
    @State private var recetteOuverte: Recette?
    @State private var premiumAffiche = false

    init(acces: AccesContenuSource) {
        _viewModel = State(initialValue: RecettesViewModel(source: RecettesRepository.partage, acces: acces))
    }

    var body: some View {
        RecettesView(viewModel: viewModel) { recette in
            if viewModel.estVerrouillee(recette) { premiumAffiche = true } else { recetteOuverte = recette }
        }
        .navigationDestination(item: $recetteOuverte) { RecetteDetailView(recette: $0) }
        .sheet(isPresented: $premiumAffiche) { PremiumProvisoire() }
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
