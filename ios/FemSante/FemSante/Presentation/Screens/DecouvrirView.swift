import SwiftUI
import os

/// Onglet « Découvrir » : la bibliotheque de contenus (nutrition, bien-etre, boite a outils).
/// Equivalent de `fragment_explore.xml` + `ExploreFragment` (Android) : un titre et quatre boutons
/// qui ouvriront chacun leur section (la navigation arrive quand les sections existeront).
struct DecouvrirView: View {
    @State private var nutritionOuverte = false

    var onOuvrir: (RubriqueDecouvrir) -> Void = { rubrique in
        Logger(subsystem: "fr.femsante.app", category: "navigation")
            .info("Navigation : vers \(rubrique.titre, privacy: .public) (section pas encore construite)")
    }

    var body: some View {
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
        .fullScreenCover(isPresented: $nutritionOuverte) { NutritionView(onglet: ongletNutritionInitial) }
        #if DEBUG
        .onAppear { if UserDefaults.standard.bool(forKey: "ouvrirNutrition") { nutritionOuverte = true } }
        #endif
    }

    private var ongletNutritionInitial: OngletNutrition {
        #if DEBUG
        // Pour verifier un onglet sans cliquer : `-ouvrirNutrition YES -ongletNutrition liste`.
        return UserDefaults.standard.string(forKey: "ongletNutrition").flatMap(OngletNutrition.init(rawValue:)) ?? .recettes
        #else
        return .recettes
        #endif
    }
}

extension DecouvrirView {
    /// Seule « Nutrition » existe pour l'instant ; les autres rubriques restent a construire.
    fileprivate func ouvrir(_ rubrique: RubriqueDecouvrir) {
        if rubrique == .nutrition { nutritionOuverte = true } else { onOuvrir(rubrique) }
    }
}

#Preview {
    DecouvrirView()
}
