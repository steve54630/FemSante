import SwiftUI

/// Micronutriments branche sur les vraies donnees : la fiche s'ouvre en feuille, un contenu premium
/// sans acces ouvre l'ecran premium provisoire.
struct MicronutrimentsEcran: View {
    @State private var viewModel: MicronutrimentsViewModel
    @State private var ficheOuverte: Micronutriment?
    @State private var premiumAffiche = false

    init(acces: AccesContenuSource) {
        _viewModel = State(initialValue: MicronutrimentsViewModel(source: MicronutrimentsRepository.partage, acces: acces))
    }

    var body: some View {
        MicronutrimentsView(viewModel: viewModel) { fiche in
            if viewModel.estVerrouillee(fiche) { premiumAffiche = true } else { ficheOuverte = fiche }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .sheet(item: $ficheOuverte) { FicheMicronutrimentView(fiche: $0) }
        .sheet(isPresented: $premiumAffiche) { PremiumProvisoire() }
        #if DEBUG
        .toolbar { ToolbarItem(placement: .topBarTrailing) { Menu("Démo") { ToggleAccesDemo() } } }
        #endif
        #if DEBUG
        .onAppear {
            // Pour verifier une fiche sans cliquer : `-ouvrirMicronutriment vitamine-a`.
            if let id = UserDefaults.standard.string(forKey: "ouvrirMicronutriment") {
                ficheOuverte = MicronutrimentsRepository.partage.fiches().first { $0.id == id }
            }
            if UserDefaults.standard.string(forKey: "modeMicronutriments") == "interactions" { viewModel.mode = .interactions }
        }
        #endif
    }
}
