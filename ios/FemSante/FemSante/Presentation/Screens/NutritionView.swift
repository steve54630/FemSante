import SwiftUI

/// Module « Nutrition » (`AlimActivity`, Android) : sa **propre barre du bas** (Recettes, Ma liste,
/// Ressources), presentee en plein ecran par-dessus les onglets principaux, comme l'activite Android.
/// Navigation sur 2 niveaux au plus : Decouvrir > Nutrition (3 onglets) > fiche d'une recette.
struct NutritionView: View {
    @Environment(\.dismiss) private var fermer
    @Environment(ListeCoursesStore.self) private var liste
    @Environment(AccesContenuStore.self) private var acces
    @Environment(ServicesCycle.self) private var cycle
    @State private var onglet: OngletNutrition

    init(onglet: OngletNutrition = .recettes) {
        _onglet = State(initialValue: onglet)
    }

    var body: some View {
        TabView(selection: $onglet) {
            ForEach(OngletNutrition.allCases) { cible in
                NavigationStack {
                    contenu(de: cible)
                        .navigationBarTitleDisplayMode(.inline)
                        .toolbar { ToolbarItem(placement: .topBarLeading) { boutonRetour } }
                }
                .tabItem { Label(cible.titre, systemImage: cible.icone) }
                .badge(cible == .liste ? liste.selections.count : 0) // masque quand la liste est vide
                .tag(cible)
            }
        }
        .tint(Color.bleuApp)
    }

    @ViewBuilder
    private func contenu(de cible: OngletNutrition) -> some View {
        switch cible {
        case .recettes: RecettesEcran(acces: acces, phase: cycle.phaseActuelle())
        case .liste:
            ListeCoursesEcran(liste: liste, recettes: RecettesRepository.partage) { onglet = .recettes }
        case .ressources: RessourcesEcran()
        }
    }

    /// Remplace le bouton Retour d'Android : revient a Decouvrir.
    private var boutonRetour: some View {
        Button { fermer() } label: {
            Label("Découvrir", systemImage: "chevron.left")
        }
        .accessibilityLabel("Retour à Découvrir")
    }
}
