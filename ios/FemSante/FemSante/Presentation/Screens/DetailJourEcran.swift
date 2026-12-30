import SwiftUI

struct DetailJourEcran: View {
    @State private var viewModel: DetailJourViewModel

    init(viewModel: DetailJourViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        DetailJourView(viewModel: viewModel)
            .onAppear { viewModel.charger() } // aussi au retour d'un ecran, comme `onResume`
    }
}
