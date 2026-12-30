import SwiftUI

/// Feuille du bas : categories de symptome a cocher, apercu du nombre de resultats
/// (`bottom_sheet_plant_filters.xml`). Les choix ne s'appliquent qu'au tap sur « Voir les resultats ».
struct FeuilleFiltresPlantes: View {
    let viewModel: LexiquePlantesViewModel
    @Environment(\.dismiss) private var fermer
    @State private var enAttente: Set<CategorieSymptome> = []

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Catégories de symptôme")
                .font(Police.texte(20, gras: true, relativeTo: .title3))
                .padding(.bottom, 8)
                .accessibilityAddTraits(.isHeader)

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(viewModel.categoriesDisponibles) { categorie in
                        let cochee = enAttente.contains(categorie)
                        Button {
                            if cochee { enAttente.remove(categorie) } else { enAttente.insert(categorie) }
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: cochee ? "checkmark.square.fill" : "square")
                                    .font(.system(size: 22))
                                    .foregroundStyle(cochee ? Color.bleuApp : Color.secondary)
                                Text(categorie.libelle).font(Police.texte(16)).foregroundStyle(Color.primary)
                                Spacer()
                            }
                            .frame(minHeight: 48)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(cochee ? .isSelected : [])
                    }
                }
            }

            HStack {
                Button("Réinitialiser") { enAttente = [] }
                    .font(Police.texte(16, gras: true)).foregroundStyle(Color.bleuApp).frame(minHeight: 48)
                Spacer()
                Bouton(titre: "Voir les résultats (\(viewModel.apercu(categories: enAttente)))", style: .action) {
                    viewModel.categories = enAttente
                    fermer()
                }
            }
            .padding(.top, 8)
        }
        .padding(.horizontal, 24).padding(.top, 20).padding(.bottom, 12)
        .onAppear { enAttente = viewModel.categories }
    }
}
