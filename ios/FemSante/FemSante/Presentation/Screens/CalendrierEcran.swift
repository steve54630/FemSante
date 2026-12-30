import SwiftUI

/// Onglet Calendrier branche sur la base chiffree et le calcul du cycle partage avec Android.
/// Grille du mois, puis detail d'un jour (un seul niveau de navigation).
struct CalendrierEcran: View {
    @State private var viewModel: CalendrierViewModel
    @State private var jourOuvert: JourCalendaire?
    private let detail: (JourCalendaire) -> DetailJourViewModel

    init(services: ServicesCycle) {
        #if DEBUG
        // `-ouvrirJour 2026-12-30` : ouvre directement le detail de ce jour.
        if let iso = UserDefaults.standard.string(forKey: "ouvrirJour"), let jour = JourCalendaire(iso: iso) { _jourOuvert = State(initialValue: jour) }
        // `-calendrierDemo YES` : donnees en memoire (sans compte, sans toucher a la base).
        if UserDefaults.standard.bool(forKey: "calendrierDemo") {
            let demo = CalendrierDemo()
            _viewModel = State(initialValue: CalendrierViewModel(cycle: demo, journal: demo, reglages: services.reglages, calcul: services.calcul))
            detail = { DetailJourViewModel(jour: $0, cycle: demo, reglages: services.reglages, calcul: services.calcul, peutEnregistrer: true) }
            return
        }
        #endif
        _viewModel = State(initialValue: CalendrierViewModel(cycle: services.cycle, journal: services.journal,
                                                             reglages: services.reglages, calcul: services.calcul))
        detail = { DetailJourViewModel(jour: $0, cycle: services.cycle, reglages: services.reglages, calcul: services.calcul,
                                       peutEnregistrer: services.peutEnregistrer) }
    }

    var body: some View {
        NavigationStack {
            CalendrierView(viewModel: viewModel) { jourOuvert = $0 }
                .onAppear { viewModel.rafraichir() } // aussi au retour du detail : la grille suit la saisie
                .navigationDestination(item: $jourOuvert) { DetailJourEcran(viewModel: detail($0)) }
                .toolbar(.hidden, for: .navigationBar)
        }
        .tint(Color.bleuApp)
    }
}
