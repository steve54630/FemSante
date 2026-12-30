import SwiftUI

/// Detail d'un jour : suivi du cycle (regles, flux, spotting) et phase estimee (`activity_day_detail`, Android).
/// Sous le cycle : le resume du journal du jour (lecture et suppression ; la saisie arrive ensuite).
struct DetailJourView: View {
    let viewModel: DetailJourViewModel
    var onAjouter: () -> Void = {}
    var onModifier: () -> Void = {}

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Espacement.l) {
                Text(viewModel.titre)
                    .font(Police.titre(32))
                    .minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
                carteCycle
                journal
            }
            .padding(.horizontal, Espacement.l)
            .padding(.bottom, Espacement.l)
        }
        .fondAppli()
        .navigationBarTitleDisplayMode(.inline)
        .confirmationDialog("Supprimer le suivi ?", isPresented: Binding(get: { viewModel.suppressionDemandee }, set: { viewModel.suppressionDemandee = $0 }),
                            titleVisibility: .visible) {
            Button("Supprimer", role: .destructive) { viewModel.supprimerEntree() }
            Button("Annuler", role: .cancel) {}
        } message: { Text("Cette action est irréversible.") }
        .alert("Enregistrement impossible", isPresented: Binding(get: { viewModel.erreur != nil }, set: { if !$0 { viewModel.erreur = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(viewModel.erreur ?? "") }
    }

    @ViewBuilder
    private var journal: some View {
        if let resume = viewModel.resume {
            HStack {
                Text("Résumé du jour").font(Police.texte(20, gras: true, relativeTo: .title3)).accessibilityAddTraits(.isHeader)
                Spacer()
                Button { viewModel.suppressionDemandee = true } label: {
                    Image(systemName: "trash").font(.title3).frame(width: 48, height: 48)
                }
                .tint(Color.bleuApp)
                .accessibilityLabel("Supprimer l'entrée")
                Button(action: onModifier) {
                    Image(systemName: "pencil").font(.title3).frame(width: 48, height: 48)
                }
                .tint(Color.bleuApp)
                .accessibilityLabel("Modifier l'entrée")
            }
            ForEach(resume.sections, id: \.titre) { section in
                CarteSection(titre: section.titre) {
                    VStack(alignment: .leading, spacing: Espacement.s) {
                        ForEach(section.lignes, id: \.self) { Text($0).font(Police.texte(16)) }
                    }
                }
            }
        } else {
            CarteSection(titre: "Journal") {
                VStack(alignment: .leading, spacing: Espacement.s) {
                    Text(viewModel.messageSansSuivi).font(Police.texte(16, gras: true))
                    Text("Aucune donnée enregistrée pour cette journée.").font(Police.texte(15)).foregroundStyle(.secondary)
                    Bouton(titre: "Ajouter un suivi", style: .principal, icone: "plus", action: onAjouter)
                }
            }
        }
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
