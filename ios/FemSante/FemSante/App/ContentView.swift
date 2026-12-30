import SwiftUI

/// Racine de l'interface : la barre d'onglets. Equivalent de `HomeActivity` + `BottomNavigationView`.
///
/// Chaque onglet garde son etat quand on change d'onglet (comme le add/hide/show d'Android).
///
/// Ecart assume avec Android (barre pleine `blue_app`, icones blanches) : sur iOS 26 et plus, la
/// barre d'onglets est une capsule en verre qui ignore la couleur de fond, et du blanc dessus serait
/// illisible. On garde la barre systeme et on teinte l'onglet actif en `blue_app`.
struct ContentView: View {
    @Environment(ServicesCycle.self) private var cycle
    @State private var ongletActif: Onglet

    init() {
        #if DEBUG
        // Pratique pour verifier un onglet sans cliquer : lancer avec `-ongletInitial decouvrir`.
        let demande = UserDefaults.standard.string(forKey: "ongletInitial").flatMap(Onglet.init(rawValue:))
        _ongletActif = State(initialValue: demande ?? .pourToi)
        #else
        _ongletActif = State(initialValue: .pourToi)
        #endif
    }

    var body: some View {
        TabView(selection: $ongletActif) {
            ForEach(Onglet.allCases) { onglet in
                contenu(de: onglet)
                    .tabItem { Label(onglet.titre, systemImage: onglet.icone) }
                    .tag(onglet)
            }
        }
        .tint(Color.bleuApp)
    }

    @ViewBuilder
    private func contenu(de onglet: Onglet) -> some View {
        switch onglet {
        case .pourToi: PourToiEcran(services: cycle)
        case .decouvrir: DecouvrirView()
        case .calendrier: CalendrierEcran(services: cycle)
        case .compte: CompteEcran()
        }
    }

}
