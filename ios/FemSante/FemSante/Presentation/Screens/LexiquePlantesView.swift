import SwiftUI

/// Lexique des plantes (`activity_plant_lexicon.xml` + `PlantLexiconActivity`) : recherche par nom,
/// bouton « Filtres », liste alphabetique de cartes.
struct LexiquePlantesView: View {
    @Bindable var viewModel: LexiquePlantesViewModel
    var onOuvrir: (Plante) -> Void = { _ in }
    var onFiltres: () -> Void = {}

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 0) {
                Text("Lexique des plantes")
                    .font(Police.titre(32))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .padding(.top, 16)
                    .accessibilityAddTraits(.isHeader)

                champRecherche.padding(.top, 8)

                HStack {
                    Spacer()
                    Button(action: onFiltres) {
                        Text(viewModel.libelleFiltres)
                            .font(Police.texte(15, gras: true)).foregroundStyle(Color.bleuApp)
                            .padding(.horizontal, 20).frame(minHeight: 48)
                            .overlay(Capsule().stroke(Color.bleuApp, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.vertical, 4)

                if viewModel.plantes.isEmpty {
                    Text("Aucune plante trouvée")
                        .font(Police.texte(15)).foregroundStyle(.secondary).padding(32)
                }
                ForEach(viewModel.plantes) { plante in
                    CartePlante(plante: plante) { onOuvrir(plante) }
                }
            }
            .padding(.horizontal, 10).padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .fondAppli()
    }

    private var champRecherche: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary).accessibilityHidden(true)
            TextField("Rechercher une plante", text: $viewModel.recherche)
                .font(Police.texte(16)).submitLabel(.search).autocorrectionDisabled()
        }
        .padding(Espacement.m)
        .background(RoundedRectangle(cornerRadius: Espacement.rayonCarte).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: Espacement.rayonCarte).stroke(Color.gray.opacity(0.4), lineWidth: 1))
    }
}

/// Carte d'une plante (`item_plant_card.xml`) : nom, nom latin en italique, symptome principal.
struct CartePlante: View {
    let plante: Plante
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 2) {
                Text(plante.nom).font(Police.texte(16, gras: true)).foregroundStyle(Color.primary)
                if let latin = plante.nomLatin {
                    Text(latin).font(Police.texte(13)).italic().foregroundStyle(.secondary)
                }
                if !plante.symptomePrincipal.isEmpty {
                    Text(plante.symptomePrincipal).font(Police.texte(13)).foregroundStyle(Color.primary).lineLimit(2)
                        .padding(.top, 2)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
            .padding(14)
            .background(RoundedRectangle(cornerRadius: Espacement.rayonCarte).fill(Color.white)
                .shadow(color: .black.opacity(0.12), radius: 3, y: 1))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 6).padding(.vertical, 6)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}
