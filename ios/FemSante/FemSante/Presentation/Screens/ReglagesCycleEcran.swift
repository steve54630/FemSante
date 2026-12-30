import SwiftUI

struct ReglagesCycleEcran: View {
    @Environment(\.dismiss) private var fermer
    @State private var viewModel: ReglagesCycleViewModel

    init(source: ReglagesCycleSource) { _viewModel = State(initialValue: ReglagesCycleViewModel(source: source)) }

    var body: some View {
        ReglagesCycleView(viewModel: viewModel)
            .onChange(of: viewModel.enregistre) { _, fait in
                guard fait else { return }
                Task { try? await Task.sleep(for: .seconds(0.9)); fermer() } // le temps de lire la confirmation
            }
    }
}
