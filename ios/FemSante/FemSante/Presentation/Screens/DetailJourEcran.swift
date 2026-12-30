import SwiftUI

struct DetailJourEcran: View {
    @State private var viewModel: DetailJourViewModel
    @State private var saisie: SaisieJourViewModel?
    private let nouvelleSaisie: (JourCalendaire, JourneeJournal?) -> SaisieJourViewModel

    init(viewModel: DetailJourViewModel, saisie: @escaping (JourCalendaire, JourneeJournal?) -> SaisieJourViewModel) {
        _viewModel = State(initialValue: viewModel)
        nouvelleSaisie = saisie
        #if DEBUG
        // `-ouvrirSaisie YES` : ouvre directement la saisie du jour (captures d'ecran).
        if UserDefaults.standard.bool(forKey: "ouvrirSaisie") { _saisie = State(initialValue: saisie(viewModel.jour, viewModel.entree)) }
        #endif
    }

    var body: some View {
        DetailJourView(viewModel: viewModel,
                       onAjouter: { saisie = nouvelleSaisie(viewModel.jour, nil) },
                       onModifier: { saisie = nouvelleSaisie(viewModel.jour, viewModel.entree) })
            .onAppear { viewModel.charger() } // aussi au retour de la saisie, comme `onResume`
            .navigationDestination(isPresented: Binding(get: { saisie != nil }, set: { if !$0 { saisie = nil } })) {
                if let saisie { SaisieJourEcran(viewModel: saisie) }
            }
    }
}
