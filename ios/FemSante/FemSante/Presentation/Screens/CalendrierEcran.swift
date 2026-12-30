import SwiftUI

/// Onglet Calendrier branche sur la base chiffree et le calcul du cycle partage avec Android.
struct CalendrierEcran: View {
    @State private var viewModel: CalendrierViewModel

    init(services: ServicesCycle) {
        #if DEBUG
        // `-calendrierDemo YES` : donnees en memoire (mois en cours), sans toucher a la base.
        if UserDefaults.standard.bool(forKey: "calendrierDemo") {
            let demo = CalendrierDemo()
            _viewModel = State(initialValue: CalendrierViewModel(cycle: demo, journal: demo, reglages: services.reglages, calcul: services.calcul))
            return
        }
        #endif
        _viewModel = State(initialValue: CalendrierViewModel(cycle: services.cycle, journal: services.journal,
                                                             reglages: services.reglages, calcul: services.calcul))
    }

    var body: some View {
        CalendrierView(viewModel: viewModel)
            .onAppear { viewModel.rafraichir() }
    }
}
