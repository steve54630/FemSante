import SwiftUI

/// Onglet « Pour toi » : espace personnalise. Equivalent de `fragment_pour_toi.xml` (Android).
/// Geste du jour, bandeau incitatif, autres recommandations, etat vide. Reste a porter depuis Android : la recette du jour
/// et les micronutriments de la phase (ils dependent du cycle ; leur selection est encore Kotlin cote Android seulement).
struct PourToiView: View {
    var viewModel: PourToiViewModel
    var onRemplirJournal: () -> Void = {}
    var onOuvrir: (Recommandation) -> Void = { _ in }

    var body: some View {
        let etat = viewModel.etat
        ScrollView {
            VStack(alignment: .leading, spacing: Espacement.s) {
                Text("Pour toi")
                    .font(Police.titre())
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .accessibilityAddTraits(.isHeader)

                if etat.chargement {
                    ProgressView()
                        .tint(.orangeApp)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 40)
                } else {
                    if let geste = etat.gesteDuJour {
                        GesteDuJourCarte(recommandation: geste) { onOuvrir(geste) }
                    }
                    if !etat.aSaisieAujourdhui {
                        BandeauIncitatif(action: onRemplirJournal)
                    }
                    if !etat.autresRecommandations.isEmpty {
                        AutresRecommandations(recommandations: etat.autresRecommandations, onOuvrir: onOuvrir)
                    }
                    if etat.recommandations.isEmpty {
                        EtatVide()
                    }
                }
            }
            .padding(.horizontal, Espacement.l)
            .padding(.bottom, 24)
        }
        .task { await viewModel.rafraichir() }
    }
}

// MARK: - Composants
