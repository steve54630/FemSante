import SwiftUI

/// Boite a outils, plein ecran depuis Decouvrir. Navigation : Decouvrir > liste > fiche, ou
/// liste > lexique (la fiche d'une plante s'ouvre en feuille, comme les micronutriments).
struct BoiteAOutilsEcran: View {
    @Environment(\.dismiss) private var fermer
    @State private var viewModel = BoiteAOutilsViewModel(fiches: FichesNaturoRepository.partage, plantes: PlantesRepository.partage)
    @State private var ficheOuverte: FicheNaturo?
    @State private var lexiqueOuvert = false

    var body: some View {
        NavigationStack {
            BoiteAOutilsView(viewModel: viewModel, onOuvrirFiche: { ficheOuverte = $0 }, onOuvrirLexique: { lexiqueOuvert = true })
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button { fermer() } label: { Label("Découvrir", systemImage: "chevron.left") }
                            .accessibilityLabel("Retour à Découvrir")
                    }
                }
                .navigationDestination(item: $ficheOuverte) { FicheNaturoView(fiche: $0) }
                .navigationDestination(isPresented: $lexiqueOuvert) { LexiquePlantesEcran() }
        }
        #if DEBUG
        .onAppear {
            // Pour verifier sans cliquer : `-ouvrirFicheNaturo bouillotte` ou `-ouvrirLexique YES`.
            let defauts = UserDefaults.standard
            if let id = defauts.string(forKey: "ouvrirFicheNaturo") {
                ficheOuverte = FichesNaturoRepository.partage.fiches().first { $0.id == id }
            }
            if defauts.bool(forKey: "ouvrirLexique") { lexiqueOuvert = true }
        }
        #endif
    }
}

/// Lexique des plantes branche sur les vraies donnees.
struct LexiquePlantesEcran: View {
    @State private var viewModel = LexiquePlantesViewModel(source: PlantesRepository.partage)
    @State private var planteOuverte: Plante?
    @State private var filtresAffiches = false

    var body: some View {
        LexiquePlantesView(viewModel: viewModel, onOuvrir: { planteOuverte = $0 }, onFiltres: { filtresAffiches = true })
            .navigationBarTitleDisplayMode(.inline)
            .sheet(item: $planteOuverte) { FichePlanteView(plante: $0) }
            .sheet(isPresented: $filtresAffiches) {
                FeuilleFiltresPlantes(viewModel: viewModel).presentationDetents([.medium, .large])
            }
            #if DEBUG
            .onAppear {
                if let id = UserDefaults.standard.string(forKey: "ouvrirPlante") {
                    planteOuverte = PlantesRepository.partage.plantes().first { $0.id == id }
                }
                if UserDefaults.standard.bool(forKey: "ouvrirFiltresPlantes") { filtresAffiches = true }
            }
            #endif
    }
}
