import SwiftUI

/// Ecran Recettes branche sur les vraies donnees, avec navigation vers la fiche.
/// En DEBUG, un menu permet de fixer l'acces premium et la phase du cycle (les vraies sources
/// arriveront avec le compte et l'ecran Calendrier).
struct RecettesEcran: View {
    @State private var viewModel = RecettesViewModel(source: RecettesRepository())
    @State private var recetteOuverte: Recette?
    @State private var premiumAffiche = false

    var body: some View {
        RecettesView(viewModel: viewModel) { recette in
            if viewModel.estVerrouillee(recette) { premiumAffiche = true } else { recetteOuverte = recette }
        }
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $recetteOuverte) { RecetteDetailView(recette: $0) }
        .sheet(isPresented: $premiumAffiche) { PremiumProvisoire() }
        #if DEBUG
        .toolbar { ToolbarItem(placement: .topBarTrailing) { menuDemo } }
        #endif
    }

    #if DEBUG
    private var menuDemo: some View {
        Menu("Démo") {
            Toggle("Accès premium", isOn: $viewModel.aAcces)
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

/// Provisoire : l'ecran d'abonnement (`PremiumUpsellActivity`) n'existe pas encore sur iOS.
private struct PremiumProvisoire: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "lock.fill").font(.largeTitle).foregroundStyle(Color.orangeApp)
            Text("Contenu premium").font(Police.titre(32))
            Text("L'écran d'abonnement arrive bientôt.").font(Police.texte(16)).foregroundStyle(.secondary)
        }
        .padding(32)
        .presentationDetents([.medium])
    }
}
