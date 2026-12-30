import SwiftUI

/// Ecran « Ma liste de courses » (`fragment_shopping_list.xml` + `ShoppingListFragment`) : les recettes
/// retenues (compteur `− N +`) et les ingredients agreges, groupes par rayon et cochables.
struct ListeCoursesView: View {
    let viewModel: ListeCoursesViewModel
    var onParcourirRecettes: () -> Void = {}

    @State private var confirmationVider = false

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text("Ma liste de courses")
                    .font(Police.titre(32))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .padding(.top, 12)
                    .accessibilityAddTraits(.isHeader)

                if viewModel.estVide { etatVide } else { contenu }
            }
            .padding(16)
        }
        .alert("Vider la liste ?", isPresented: $confirmationVider) {
            Button("Vider la liste", role: .destructive) { viewModel.vider() }
            Button("Annuler", role: .cancel) {}
        } message: {
            Text("Les recettes et les ingrédients cochés seront supprimés. Cette action est irréversible.")
        }
    }

    @ViewBuilder
    private var contenu: some View {
        Text(viewModel.libelleNombreRecettes)
            .font(Police.texte(13)).foregroundStyle(.secondary)

        VStack(spacing: 0) {
            ForEach(viewModel.recettesChoisies) { choisie in
                LigneRecetteListe(choisie: choisie,
                                  onMoins: { viewModel.decrementer(choisie) },
                                  onPlus: { viewModel.incrementer(choisie) })
            }
        }
        .padding(.top, 10)

        if viewModel.nombreArticles > 0 {
            Text(viewModel.libelleProgression)
                .font(Police.texte(13, gras: true)).foregroundStyle(Color.orangeApp)
                .padding(.top, 14)
        }

        VStack(alignment: .leading, spacing: 0) {
            ForEach(viewModel.sections) { section in
                Text(section.rayon.libelle.uppercased())
                    .font(Police.texte(12, gras: true)).foregroundStyle(Color.orangeApp)
                    .padding(.top, 14).padding(.bottom, 4)
                    .accessibilityAddTraits(.isHeader)
                // Les articles coches descendent en bas de leur rayon (tri stable : l'ordre alphabetique est conserve).
                ForEach(section.articles.filter { !viewModel.coches.contains($0.nom) }
                        + section.articles.filter { viewModel.coches.contains($0.nom) }) { article in
                    LigneArticleCourses(article: article, estCoche: viewModel.coches.contains(article.nom)) {
                        viewModel.basculer(article)
                    }
                }
            }
        }
        .padding(.top, 8)

        Button { confirmationVider = true } label: {
            Label("Vider la liste", systemImage: "trash")
                .font(Police.texte(14, gras: true))
                .foregroundStyle(Color.bleuApp)
                .frame(minHeight: 48)
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
        .padding(.top, 8)
    }

    private var etatVide: some View {
        VStack(spacing: 16) {
            Text("Ta liste est vide.\nAjoute des recettes depuis leur fiche 🛒")
                .font(Police.texte(15)).foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.top, 56)
            Bouton(titre: "Parcourir les recettes", action: onParcourirRecettes)
        }
        .frame(maxWidth: .infinity)
    }
}
