import SwiftUI

/// Boite a outils (`activity_toolbox.xml` + `ToolboxActivity`) : titre, puis les fiches par categorie ;
/// le lexique des plantes ferme la section Phytotherapie.
struct BoiteAOutilsView: View {
    let viewModel: BoiteAOutilsViewModel
    var onOuvrirFiche: (FicheNaturo) -> Void = { _ in }
    var onOuvrirLexique: () -> Void = {}

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                Text("Boîte à outils")
                    .font(Police.titre(52))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 20)
                    .accessibilityAddTraits(.isHeader)

                if viewModel.estVide {
                    Text("Aucun contenu pour le moment.")
                        .font(Police.texte(15)).foregroundStyle(.secondary).padding(32)
                }

                ForEach(viewModel.sections) { section in
                    EnteteSectionNaturo(categorie: section.categorie)
                    ForEach(section.fiches) { fiche in
                        CarteNaturo(titre: fiche.titre, description: fiche.resume) { onOuvrirFiche(fiche) }
                    }
                    if section.avecLexique {
                        CarteNaturo(titre: "LEXIQUE DES PLANTES", description: viewModel.descriptionLexique, action: onOuvrirLexique)
                    }
                }
            }
            .padding(.horizontal, 10).padding(.bottom, 24)
        }
        .fondAppli()
    }
}

