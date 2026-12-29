import SwiftUI

/// Racine de l'interface. Pour l'instant : l'ecran « Pour toi » seul (navigation a l'etape 4).
struct ContentView: View {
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

#Preview {
    ContentView()
}
