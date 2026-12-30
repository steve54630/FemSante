import SwiftUI

/// Ecran d'un module (`activity_bien_tete.xml` / `activity_bien_corps.xml`) : selecteur Videos /
/// Audios (Tete seulement), puces de theme, grille de cartes. Un tap lance le contenu (`onOuvrir`).
struct ModuleMediaView: View {
    @Bindable var viewModel: ModuleMediaViewModel
    var onOuvrir: (ContenuMedia) -> Void = { _ in }

    private let colonnes = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        VStack(spacing: 0) {
            Text(viewModel.module.titre)
                .font(Police.titre(32)).multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 48)
                .padding(.top, 16).padding(.bottom, 8)
                .accessibilityAddTraits(.isHeader)

            if viewModel.types.count > 1 {
                Picker("Type", selection: $viewModel.type) {
                    ForEach(viewModel.types) { Text($0.libelle).tag($0) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 6)
            }

            puces

            ZStack {
                ScrollView {
                    LazyVGrid(columns: colonnes, spacing: 12) {
                        ForEach(viewModel.contenus) { contenu in
                            CarteMedia(contenu: contenu, verrouille: viewModel.estVerrouille(contenu)) { onOuvrir(contenu) }
                        }
                    }
                    .padding(.horizontal, 6).padding(.top, 4).padding(.bottom, 16)
                }
                if viewModel.contenus.isEmpty {
                    Text("Aucun contenu pour ce filtre.").font(Police.texte(15)).foregroundStyle(.secondary).padding(32)
                }
            }
        }
        .padding(.horizontal, 10)
        .fondAppli()
    }

    private var puces: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                PuceFiltre(titre: "Tout", active: viewModel.categorie == nil) { viewModel.categorie = nil }
                ForEach(viewModel.categories, id: \.self) { categorie in
                    PuceFiltre(titre: categorie.libelle, active: viewModel.categorie == categorie) { viewModel.categorie = categorie }
                }
            }
            .padding(.horizontal, 6)
        }
        .padding(.top, 8)
    }
}
