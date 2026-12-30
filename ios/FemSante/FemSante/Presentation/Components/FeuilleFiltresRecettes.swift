import SwiftUI

/// Feuille du bas : tags dietetiques a cocher, apercu du nombre de resultats
/// (`bottom_sheet_recipe_filters.xml`). Les choix ne s'appliquent qu'au tap sur « Voir les resultats ».
struct FeuilleFiltresRecettes: View {
    let viewModel: RecettesViewModel
    @Environment(\.dismiss) private var fermer
    @State private var enAttente: Set<String> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Filtres")
                .font(Police.texte(20, gras: true, relativeTo: .title3))
                .padding(.bottom, 8)
                .accessibilityAddTraits(.isHeader)

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(TagsRecettes.tous, id: \.self) { tag in
                        Button {
                            if enAttente.contains(tag) { enAttente.remove(tag) } else { enAttente.insert(tag) }
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: enAttente.contains(tag) ? "checkmark.square.fill" : "square")
                                    .font(.system(size: 22))
                                    .foregroundStyle(enAttente.contains(tag) ? Color.bleuApp : Color.secondary)
                                Text(tag).font(Police.texte(16)).foregroundStyle(Color.primary)
                                Spacer()
                            }
                            .frame(minHeight: 48)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(enAttente.contains(tag) ? .isSelected : [])
                    }
                }
            }

            HStack {
                Button("Réinitialiser") { enAttente = [] }
                    .font(Police.texte(16, gras: true))
                    .foregroundStyle(Color.bleuApp)
                    .frame(minHeight: 48)
                Spacer()
                Bouton(titre: "Voir les résultats (\(viewModel.apercu(tags: enAttente)))", style: .action) {
                    viewModel.tagsSelectionnes = enAttente
                    fermer()
                }
            }
            .padding(.top, 8)
        }
        .padding(.horizontal, 24).padding(.top, 20).padding(.bottom, 12)
        .onAppear { enAttente = viewModel.tagsSelectionnes }
    }
}
