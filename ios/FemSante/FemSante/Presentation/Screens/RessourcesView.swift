import SwiftUI

/// Ecran « Ressources nutrition » (`fragment_ressource.xml` + `RessourceFragment`) : grand titre,
/// puis une carte par fiche PDF et par raccourci, sur le fond de l'appli.
struct RessourcesView: View {
    let viewModel: RessourcesViewModel
    var onOuvrir: (LigneRessource) -> Void = { _ in }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Text("Ressources nutrition")
                    .font(Police.titre(52))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.top, 20)
                    .accessibilityAddTraits(.isHeader)

                VStack(spacing: 0) {
                    ForEach(viewModel.lignes) { ligne in
                        CarteRessource(ligne: ligne) { onOuvrir(ligne) }
                    }
                }
                .padding(.top, Espacement.l)
                .padding(.horizontal, 10)
                .padding(.bottom, Espacement.l)
            }
        }
        .fondAppli()
    }
}
