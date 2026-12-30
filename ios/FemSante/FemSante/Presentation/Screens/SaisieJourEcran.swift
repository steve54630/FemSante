import SwiftUI

struct SaisieJourEcran: View {
    @State private var viewModel: SaisieJourViewModel

    init(viewModel: SaisieJourViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View { SaisieJourView(viewModel: viewModel) }
}
