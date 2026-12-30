import SwiftUI

/// Module Micronutriments (`activity_micronutrients.xml` + `MicronutrientsActivity`) : selecteur
/// Fiches / Interactions, puces de groupe, cartes. Les fiches s'ouvrent en feuille (`onOuvrir`).
struct MicronutrimentsView: View {
    @Bindable var viewModel: MicronutrimentsViewModel
    var onOuvrir: (Micronutriment) -> Void = { _ in }

    var body: some View {
        VStack(spacing: 0) {
            Text("Micronutriments")
                .font(Police.titre(32))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 48)
                .padding(.top, 16).padding(.bottom, 8)
                .accessibilityAddTraits(.isHeader)

            Picker("Mode", selection: $viewModel.mode) {
                ForEach(MicronutrimentsViewModel.Mode.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal, 6)

            if viewModel.mode == .fiches { puces }

            ZStack {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        if viewModel.mode == .fiches {
                            ForEach(viewModel.fiches) { fiche in
                                CarteMicronutriment(fiche: fiche, verrouillee: viewModel.estVerrouillee(fiche)) {
                                    onOuvrir(fiche)
                                }
                            }
                        } else {
                            ForEach(viewModel.interactions) { CarteInteraction(interaction: $0) }
                        }
                    }
                    .padding(.top, 4).padding(.bottom, 16)
                }
                if viewModel.mode == .fiches && viewModel.fiches.isEmpty {
                    Text("Aucun contenu pour ce filtre.")
                        .font(Police.texte(15)).foregroundStyle(.secondary).padding(32)
                }
            }
        }
        .padding(.horizontal, 10)
    }

    private var puces: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                PuceFiltre(titre: "Tout", active: viewModel.groupe == nil) { viewModel.groupe = nil }
                ForEach(viewModel.groupes) { groupe in
                    PuceFiltre(titre: groupe.libelle, active: viewModel.groupe == groupe) { viewModel.groupe = groupe }
                }
            }
            .padding(.horizontal, 6)
        }
        .padding(.top, 8)
    }
}
