import SwiftUI

/// Onglet « Pour toi » : espace personnalise. Equivalent de `fragment_pour_toi.xml` (Android).
/// Pour l'instant : geste du jour, bandeau incitatif, autres recommandations, etat vide.
/// (La recette du jour et les micronutriments dependent du cycle : plus tard.)
struct PourToiView: View {
    var viewModel: PourToiViewModel
    var onRemplirJournal: () -> Void = {}
    var onOuvrir: (Recommandation) -> Void = { _ in }

    var body: some View {
        let etat = viewModel.etat
        ScrollView {
            VStack(alignment: .leading, spacing: Espacement.s) {
                Text("Pour toi")
                    .font(.system(size: 40, weight: .bold)) // lato_bold : police a embarquer plus tard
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

private struct Carte<Contenu: View>: View {
    @ViewBuilder var contenu: Contenu
    var body: some View {
        contenu
            .padding(Espacement.l)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: Espacement.rayonCarte))
            .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
    }
}

private struct BoutonAction: View {
    let titre: String
    var icone: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icone { Image(systemName: icone) }
                Text(titre).fontWeight(.semibold)
            }
            .padding(.horizontal, 20)
            .frame(minHeight: 48) // cible tactile >= 48
            .background(Color.jauneApp, in: Capsule())
            .foregroundStyle(.black)
        }
    }
}

private struct GesteDuJourCarte: View {
    let recommandation: Recommandation
    let ouvrir: () -> Void

    var body: some View {
        Carte {
            VStack(alignment: .leading, spacing: Espacement.s) {
                Text("Ton geste du jour")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Color.orangeApp)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Aujourd'hui, tu pourrais essayer :").font(.system(size: 14))
                    Text(recommandation.titre).font(.system(size: 18, weight: .bold))
                }
                BoutonAction(titre: "Découvrir", icone: "play.fill", action: ouvrir)
                    .padding(.top, Espacement.xs)
                    .accessibilityLabel("Découvrir \(recommandation.titre)")
            }
        }
    }
}

private struct BandeauIncitatif: View {
    let action: () -> Void

    var body: some View {
        VStack(alignment: .trailing, spacing: Espacement.s) {
            Text("Pour des recommandations plus personnalisées, renseigne ton ressenti du jour dans ton journal.")
                .font(.system(size: 13))
                .frame(maxWidth: .infinity, alignment: .leading)
            BoutonAction(titre: "Remplir mon journal", action: action)
        }
        .padding(Espacement.m)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.bleuApp, lineWidth: 1))
        .padding(.top, Espacement.s)
    }
}

private struct AutresRecommandations: View {
    let recommandations: [Recommandation]
    let onOuvrir: (Recommandation) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Espacement.s) {
            Text("Recommandé pour toi")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Color.jauneApp)
                .padding(.top, 20)
                .accessibilityAddTraits(.isHeader)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(recommandations) { reco in
                        CarteRecommandation(recommandation: reco) { onOuvrir(reco) }
                    }
                }
                .padding(.vertical, Espacement.xs)
            }
        }
    }
}

private struct CarteRecommandation: View {
    let recommandation: Recommandation
    let ouvrir: () -> Void

    var body: some View {
        Button(action: ouvrir) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Recommandé pour toi")
                    .font(.system(size: 9))
                    .padding(.horizontal, 6).padding(.vertical, 1)
                    .background(Color.jauneApp, in: RoundedRectangle(cornerRadius: 12))
                Text(recommandation.titre)
                    .font(.system(size: 13))
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.leading)
            }
            .foregroundStyle(.black)
            .padding(10)
            .frame(width: 150, alignment: .leading)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.jauneApp, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(recommandation.titre)
        .accessibilityHint("Recommandé pour toi")
    }
}

private struct EtatVide: View {
    var body: some View {
        VStack(spacing: Espacement.m) {
            Image(systemName: "sparkles")
                .font(.system(size: 40))
                .foregroundStyle(Color.orangeApp)
                .accessibilityHidden(true)
            Text("Rien de particulier à te proposer aujourd'hui.\nPrends soin de toi, à ton rythme 🌿")
                .font(.system(size: 15))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .accessibilityElement(children: .combine)
    }
}
