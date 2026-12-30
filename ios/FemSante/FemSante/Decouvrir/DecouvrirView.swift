import SwiftUI
import os

/// Les quatre rubriques de la bibliotheque, dans l'ordre d'Android (`fragment_explore.xml`).
enum RubriqueDecouvrir: CaseIterable, Identifiable {
    case nutrition, bienDansTaTete, bienDansTonCorps, boiteAOutils

    var id: Self { self }

    /// Libelles de `strings.xml` : option_alim, option_tete, option_corps, option_outils.
    var titre: String {
        switch self {
        case .nutrition: "Nutrition"
        case .bienDansTaTete: "Bien dans ta tête"
        case .bienDansTonCorps: "Bien dans ton corps"
        case .boiteAOutils: "Boîte à outils"
        }
    }
}

/// Onglet « Découvrir » : la bibliotheque de contenus (nutrition, bien-etre, boite a outils).
/// Equivalent de `fragment_explore.xml` + `ExploreFragment` (Android) : un titre et quatre boutons
/// qui ouvriront chacun leur section (la navigation arrive quand les sections existeront).
struct DecouvrirView: View {
    @State private var chemin: [RubriqueDecouvrir] = []

    var onOuvrir: (RubriqueDecouvrir) -> Void = { rubrique in
        Logger(subsystem: "fr.femsante.app", category: "navigation")
            .info("Navigation : vers \(rubrique.titre, privacy: .public) (section pas encore construite)")
    }

    var body: some View {
        NavigationStack(path: $chemin) {
            accueil
                .navigationDestination(for: RubriqueDecouvrir.self) { rubrique in
                    switch rubrique {
                    case .nutrition: RecettesEcran()
                    default: EmptyView()
                    }
                }
        }
    }

    private var accueil: some View {
        ScrollView {
            VStack(spacing: 0) {
                Text("Découvrir")
                    .font(Police.titre())
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .accessibilityAddTraits(.isHeader)

                ForEach(Array(RubriqueDecouvrir.allCases.enumerated()), id: \.element) { index, rubrique in
                    Bouton(titre: rubrique.titre) { ouvrir(rubrique) }
                        .padding(.top, index == 0 ? 16 : 24) // marges d'Android : 16 puis 24
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.bottom, 24)
        }
        .fondAppli()
        .toolbar(.hidden, for: .navigationBar)
    }
}

extension DecouvrirView {
    /// Seule « Nutrition » (Recettes) existe pour l'instant ; les autres rubriques restent a construire.
    fileprivate func ouvrir(_ rubrique: RubriqueDecouvrir) {
        if rubrique == .nutrition { chemin.append(rubrique) } else { onOuvrir(rubrique) }
    }
}

#Preview {
    DecouvrirView()
}
