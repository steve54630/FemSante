import SwiftUI

/// Ecran « Recettes » (`fragment_alim.xml` + `AlimFragment`) : titre compact, puces de categorie,
/// « Ma phase » + bouton Filtres, grille de cartes photo a 2 colonnes, etat vide.
struct RecettesView: View {
    @Bindable var viewModel: RecettesViewModel
    var onOuvrir: (Recette) -> Void = { _ in }

    @State private var feuilleFiltres = false

    private let colonnes = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        VStack(spacing: 0) {
            Text("Recettes")
                .font(Police.titre(32))
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 48)
                .padding(.top, 16).padding(.bottom, 4)
                .accessibilityAddTraits(.isHeader)

            puces
            ligneFiltres

            ZStack {
                grille
                if viewModel.recettes.isEmpty { etatVide }
            }
        }
        .padding(.horizontal, 10)
        .sheet(isPresented: $feuilleFiltres) {
            FeuilleFiltresRecettes(viewModel: viewModel)
                .presentationDetents([.medium, .large])
        }
    }

    // Categorie : choix unique, « Tout » par defaut (selectionRequired).
    private var puces: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                PuceFiltre(titre: "Tout", active: viewModel.categorie == nil) { viewModel.categorie = nil }
                ForEach(CategorieRecette.allCases) { categorie in
                    PuceFiltre(titre: categorie.libelleFiltre, active: viewModel.categorie == categorie) {
                        viewModel.categorie = categorie
                    }
                }
            }
            .padding(.horizontal, 6)
        }
    }

    private var ligneFiltres: some View {
        HStack {
            if viewModel.phaseDisponible {
                PuceFiltre(titre: "Ma phase", active: viewModel.phaseSeulement) {
                    viewModel.phaseSeulement.toggle()
                }
            }
            Spacer()
            Button { feuilleFiltres = true } label: {
                Label(viewModel.libelleBoutonFiltres, systemImage: "line.3.horizontal.decrease")
                    .font(Police.texte(14))
                    .padding(.horizontal, 16).frame(minHeight: 40)
                    .overlay(Capsule().stroke(Color.gray.opacity(0.5), lineWidth: 1))
                    .foregroundStyle(Color.bleuApp)
            }
        }
        .padding(.horizontal, 6).padding(.top, 2)
    }

    private var grille: some View {
        ScrollView {
            LazyVGrid(columns: colonnes, spacing: 12) {
                ForEach(viewModel.recettes) { recette in
                    CarteRecette(recette: recette, verrouillee: viewModel.estVerrouillee(recette)) {
                        onOuvrir(recette)
                    }
                }
            }
            .padding(.horizontal, 6).padding(.top, 4).padding(.bottom, 16)
        }
    }

    private var etatVide: some View {
        VStack(spacing: 8) {
            Text("Aucune recette ne correspond à ta sélection.")
                .font(Police.texte(15))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("Réinitialiser") { viewModel.reinitialiserFiltres() }
                .font(Police.texte(15, gras: true))
                .foregroundStyle(Color.bleuApp)
                .frame(minHeight: 48)
        }
        .padding(32)
    }
}

/// Puce de filtre (`Widget.Material3.Chip.Filter`) : coche et fond doux quand elle est active.
struct PuceFiltre: View {
    let titre: String
    let active: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if active { Image(systemName: "checkmark").font(.system(size: 12, weight: .semibold)) }
                Text(titre).font(Police.texte(14))
            }
            .foregroundStyle(Color.primary)
            .padding(.horizontal, 12).frame(minHeight: 32)
            .background(Capsule().fill(active ? Color.jauneDoux : .clear))
            .overlay(Capsule().stroke(active ? Color.jauneApp : Color.gray.opacity(0.5), lineWidth: 1))
            .padding(.vertical, 8) // zone tactile de 48 pt
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(active ? .isSelected : [])
    }
}

/// Carte d'une recette (`item_recipe_card.xml`) : photo de 120 pt, cadenas si premium sans acces,
/// titre sur 2 lignes max, « 22 min · Entree ».
struct CarteRecette: View {
    let recette: Recette
    let verrouillee: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .topTrailing) {
                    Color.clear.frame(height: 120)
                        .overlay { PhotoRecette(id: recette.id) }
                        .clipped()
                    if verrouillee {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.primary)
                            .padding(6)
                            .accessibilityLabel("Contenu premium")
                    }
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(recette.titre)
                        .font(Police.texte(14, gras: true))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, minHeight: 36, alignment: .topLeading) // 2 lignes : cartes alignees
                    Text(recette.ligneMeta)
                        .font(Police.texte(12))
                        .foregroundStyle(.secondary)
                }
                .padding(10)
            }
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: Espacement.rayonCarte))
            .background(RoundedRectangle(cornerRadius: Espacement.rayonCarte).fill(Color.white)
                .shadow(color: .black.opacity(0.12), radius: 3, y: 1))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(verrouillee ? "Contenu premium" : "")
    }
}
