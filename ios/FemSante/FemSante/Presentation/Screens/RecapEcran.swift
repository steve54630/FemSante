import SwiftUI

struct RecapEcran: View {
    @State private var viewModel: RecapViewModel
    @State private var apercuOuvert = false

    init(source: RecapSource?, reglages: ReglagesCycleSource, peutGenerer: Bool) {
        let vm = RecapViewModel(source: source, reglages: reglages, peutGenerer: peutGenerer)
        #if DEBUG
        // `-recapDetail journal` et `-recapPeriode 6` : preselection (captures d'ecran).
        if UserDefaults.standard.string(forKey: "recapDetail") == "journal" { vm.detail = .journal }
        if let mois = UserDefaults.standard.string(forKey: "recapPeriode").flatMap(Int.init), let p = PeriodeRecap.allCases.first(where: { $0.mois == mois }) { vm.periode = p }
        #endif
        _viewModel = State(initialValue: vm)
    }

    var body: some View {
        RecapView(viewModel: viewModel) { if viewModel.creer() { apercuOuvert = true } }
            .navigationDestination(isPresented: $apercuOuvert) {
                if let fichier = viewModel.fichier { ApercuRecapView(fichier: fichier) }
            }
            .onAppear {
                #if DEBUG
                if UserDefaults.standard.bool(forKey: "recapAuto"), viewModel.fichier == nil, viewModel.creer() { apercuOuvert = true } // `-recapAuto YES`
                #endif
            }
    }
}
