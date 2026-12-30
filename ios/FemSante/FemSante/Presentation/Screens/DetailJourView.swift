import SwiftUI

/// Detail d'un jour : suivi du cycle (regles, flux, spotting) et phase estimee (`activity_day_detail`, Android).
/// Le resume du journal et sa saisie arrivent aux etapes suivantes.
struct DetailJourView: View {
    let viewModel: DetailJourViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Espacement.l) {
                Text(viewModel.titre)
                    .font(Police.titre(32))
                    .minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
                carteCycle
            }
            .padding(.horizontal, Espacement.l)
            .padding(.bottom, Espacement.l)
        }
        .fondAppli()
        .navigationBarTitleDisplayMode(.inline)
        .alert("Enregistrement impossible", isPresented: Binding(get: { viewModel.erreur != nil }, set: { if !$0 { viewModel.erreur = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(viewModel.erreur ?? "") }
    }

    private var carteCycle: some View {
        CarteSection(titre: "Suivi du cycle") {
            VStack(alignment: .leading, spacing: Espacement.m) {
                if let phase = viewModel.libellePhase {
                    Text(phase).font(Police.texte(15)).foregroundStyle(Color.bleuApp)
                }
                Toggle("Règles ce jour", isOn: Binding(get: { viewModel.estRegles }, set: { viewModel.definirRegles($0) }))
                    .font(Police.texte(16, gras: true, relativeTo: .headline))
                    .tint(Color.roseRegles)
                if viewModel.previsionAffichee {
                    Text("Prévision : décoche si tes règles ne sont pas arrivées.")
                        .font(Police.texte(13, relativeTo: .footnote)).foregroundStyle(.secondary)
                }
                if viewModel.estRegles {
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Abondance du flux").font(Police.texte(14, relativeTo: .subheadline)).foregroundStyle(.secondary)
                        HStack(spacing: Espacement.s) {
                            ForEach(NiveauFlux.allCases, id: \.self) { niveau in
                                PuceFiltre(titre: niveau.libelle, active: viewModel.flux == niveau) { viewModel.basculerFlux(niveau) }
                            }
                        }
                    }
                }
                Toggle("Spotting (pertes hors règles)", isOn: Binding(get: { viewModel.spotting }, set: { viewModel.definirSpotting($0) }))
                    .font(Police.texte(16, gras: true, relativeTo: .headline))
                    .tint(Color.roseRegles)
            }
            .animation(.snappy, value: viewModel.estRegles)
        }
    }
}

extension NiveauFlux {
    /// `cycle_flow_*`, Android.
    var libelle: String {
        switch self {
        case .leger: "Léger"
        case .moyen: "Moyen"
        case .abondant: "Abondant"
        }
    }
}
