import SwiftUI

struct EvolutionMesuresEcran: View {
    @State private var viewModel: EvolutionMesuresViewModel
    init(source: HistoriqueMesuresSource?) { _viewModel = State(initialValue: EvolutionMesuresViewModel(source: source)) }
    var body: some View { EvolutionMesuresView(viewModel: viewModel) }
}
