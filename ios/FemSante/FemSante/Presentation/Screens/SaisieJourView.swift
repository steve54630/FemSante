import SwiftUI

/// Saisie d'une journee (`activity_calendar_add`, Android) : titre, quatre onglets, bouton « Enregistrer les choix ».
/// Ecran a part : pas de barre d'onglets de l'appli. Le contenu des onglets arrive aux etapes suivantes.
struct SaisieJourView: View {
    @Bindable var viewModel: SaisieJourViewModel

    var body: some View {
        VStack(spacing: 0) {
            Text(viewModel.titre)
                .font(Police.titre(28))
                .minimumScaleFactor(0.7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, Espacement.l)
                .accessibilityAddTraits(.isHeader)
            onglets
            ScrollView {
                contenu
                    .padding(Espacement.l)
            }
            Bouton(titre: "Enregistrer les choix", style: .action, pleineLargeur: true) { viewModel.enregistrer() }
                .padding(Espacement.l)
        }
        .background(Color(.systemBackground)) // pas de vague d'accueil sur cet ecran
        .toolbar(.hidden, for: .tabBar)
        .navigationBarBackButtonHidden()
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button { viewModel.demanderAbandon() } label: {
                    Label("Retour", systemImage: "chevron.left").labelStyle(.titleAndIcon)
                }
            }
        }
        .confirmationDialog("Quitter sans enregistrer ?", isPresented: $viewModel.abandonDemande, titleVisibility: .visible) {
            Button("Quitter", role: .destructive) { dismiss() }
            Button("Continuer la saisie", role: .cancel) {}
        } message: { Text("Ta saisie du jour n'a pas été enregistrée et sera perdue.") }
        .alert("Enregistrement impossible", isPresented: Binding(get: { viewModel.erreur != nil }, set: { if !$0 { viewModel.erreur = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(viewModel.erreur ?? "") }
        .onChange(of: viewModel.enregistre) { _, fait in if fait { dismiss() } }
    }

    @Environment(\.dismiss) private var dismiss

    private var onglets: some View {
        HStack(spacing: 0) {
            ForEach(OngletSaisie.allCases, id: \.self) { onglet in
                let actif = viewModel.onglet == onglet
                Button { viewModel.onglet = onglet } label: {
                    VStack(spacing: 2) {
                        Image(systemName: onglet.icone).font(.title3).frame(height: 28)
                        Text(onglet.titre).font(Police.texte(12, gras: actif, relativeTo: .caption)).multilineTextAlignment(.center)
                            .lineLimit(2).minimumScaleFactor(0.85).fixedSize(horizontal: false, vertical: true)
                    }
                    .frame(maxWidth: .infinity, minHeight: 64, alignment: .top)
                    .padding(.vertical, 6).padding(.horizontal, 2)
                    .foregroundStyle(actif ? Color.bleuApp : .secondary)
                    .background(actif ? Color.bleuApp.opacity(0.12) : .clear, in: RoundedRectangle(cornerRadius: 12))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(onglet.titre)
                .accessibilityAddTraits(actif ? .isSelected : [])
            }
        }
        .padding(.horizontal, Espacement.m)
        .padding(.vertical, Espacement.s)
    }

    @ViewBuilder
    private var contenu: some View {
        switch viewModel.onglet {
        case .mesures: OngletMesures(mesures: $viewModel.brouillon.mesures)
        case .modeDeVie: OngletModeDeVie(brouillon: $viewModel.brouillon)
        case .moral: OngletMoral(brouillon: $viewModel.brouillon)
        case .corps:
            CarteSection(titre: viewModel.onglet.titre) {
                Text("Cet onglet arrive à la prochaine étape.").font(Police.texte(15)).foregroundStyle(.secondary)
            }
        }
    }
}
