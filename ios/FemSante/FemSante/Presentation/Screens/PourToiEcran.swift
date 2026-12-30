import SwiftUI

/// Onglet « Pour toi » avec, en DEBUG, le selecteur de scenarios de demonstration.
/// (L'appli finale lira la vraie saisie : le selecteur disparait.)
struct PourToiEcran: View {
    @State private var viewModel: PourToiViewModel
    private let saisieDemo: SaisieDemo
    #if DEBUG
    @State private var scenario: ScenarioDemo = .journeeDifficile
    #endif

    init() {
        let demo = SaisieDemo()
        saisieDemo = demo
        _viewModel = State(initialValue: PourToiViewModel(saisie: demo, catalogue: CatalogueTagsRepository()))
    }

    var body: some View {
        VStack(spacing: 0) {
            #if DEBUG
            Picker("Scénario de démonstration", selection: $scenario) {
                ForEach(ScenarioDemo.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.menu)
            .padding(.horizontal)
            .onChange(of: scenario) { _, nouveau in
                saisieDemo.scenario = nouveau
                Task { await viewModel.rafraichir() }
            }
            #endif
            PourToiView(viewModel: viewModel)
        }
    }
}
