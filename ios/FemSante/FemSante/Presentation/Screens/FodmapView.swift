import SwiftUI

/// Guide FODMAP (`activity_fodmap.xml` + `FodmapActivity`) : bloc explicatif replie, recherche,
/// puces de statut, aliments depliables dans leur carte.
struct FodmapView: View {
    @Bindable var viewModel: FodmapViewModel

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 0, pinnedViews: []) {
                Text("Guide FODMAP")
                    .font(Police.titre(52))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 20)
                    .accessibilityAddTraits(.isHeader)

                blocInfo.padding(.horizontal, Espacement.l).padding(.top, Espacement.s)
                champRecherche.padding(.horizontal, Espacement.l).padding(.top, Espacement.m)
                puces.padding(.top, Espacement.s)

                if viewModel.aliments.isEmpty {
                    Text("Aucun aliment trouvé")
                        .font(Police.texte(15)).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity).padding(.top, Espacement.l)
                }

                ForEach(viewModel.aliments) { aliment in
                    CarteAlimentFodmap(aliment: aliment, estDeplie: viewModel.estDeplie(aliment)) {
                        viewModel.basculer(aliment)
                    }
                }
                .padding(.horizontal, 4)
                .padding(.top, Espacement.s)
            }
            .padding(.bottom, Espacement.l)
        }
        .scrollDismissesKeyboard(.interactively)
        .fondAppli()
    }

    private var blocInfo: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { withAnimation { viewModel.infoDepliee.toggle() } } label: {
                Text(viewModel.infoDepliee ? "Qu'est-ce que le FODMAP ? ⌃" : "Qu'est-ce que le FODMAP ? ⌄")
                    .font(Police.texte(16, gras: true)).foregroundStyle(Color.jauneApp)
                    .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if viewModel.infoDepliee {
                Text("Les FODMAPs sont des sucres et glucides fermentescibles que l'intestin grêle absorbe mal. Chez les personnes sensibles (syndrome de l'intestin irritable, ballonnements chroniques), ils descendent dans le côlon où ils fermentent rapidement et peuvent provoquer gaz et inconfort.")
                    .font(Police.texte(14)).padding(.top, Espacement.s)
                Text("Les 4 familles").font(Police.texte(14, gras: true)).padding(.top, Espacement.m)
                Text("• Oligosaccharides : ail, oignon, blé, légumineuses…\n• Disaccharides : lactose (lait, yaourts classiques…)\n• Monosaccharides : fructose en excès (miel, pommes…)\n• Polyols : sorbitol, mannitol (champignons, prunes, édulcorants…)")
                    .font(Police.texte(14)).padding(.top, 2)
                Text("La plupart des aliments ne sont pas interdits, mais limités à une dose : une petite quantité peut être tolérée là où une portion plus généreuse devient un problème. C'est pourquoi chaque fiche indique une portion-limite plutôt qu'un simple interdit.")
                    .font(Police.texte(14)).foregroundStyle(.secondary).padding(.top, Espacement.m)
            }
        }
        .padding(Espacement.m)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Espacement.rayonCarte).fill(Color.white))
        .overlay(RoundedRectangle(cornerRadius: Espacement.rayonCarte).stroke(Color.jauneApp, lineWidth: 1))
    }

    private var champRecherche: some View {
        TextField("Rechercher un aliment", text: $viewModel.recherche)
            .font(Police.texte(16))
            .submitLabel(.search)
            .autocorrectionDisabled()
            .padding(Espacement.m)
            .background(RoundedRectangle(cornerRadius: Espacement.rayonCarte).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: Espacement.rayonCarte).stroke(Color.gray.opacity(0.4), lineWidth: 1))
    }

    private var puces: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                PuceFiltre(titre: "Tout", active: viewModel.statut == nil) { viewModel.statut = nil }
                ForEach(StatutFodmap.allCases) { statut in
                    PuceFiltre(titre: statut.libelle, active: viewModel.statut == statut) { viewModel.statut = statut }
                }
            }
            .padding(.horizontal, Espacement.l)
        }
    }
}
