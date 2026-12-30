import SwiftUI

/// Les quatre onglets, dans l'ordre d'Android (`bottom_nav_menu.xml`).
enum Onglet: String, CaseIterable, Identifiable {
    case pourToi, decouvrir, calendrier, compte
    var id: String { rawValue }

    /// Libelles de `strings.xml` : nav_pour_toi, nav_decouvrir, tab_calendar, account.
    var titre: String {
        switch self {
        case .pourToi: "Pour toi"
        case .decouvrir: "Découvrir"
        case .calendrier: "Calendrier"
        case .compte: "Mon compte"
        }
    }

    /// Equivalents SF Symbols des icones Android (coeur, boussole, calendrier, gestion de compte).
    var icone: String {
        switch self {
        case .pourToi: "heart"
        case .decouvrir: "safari"
        case .calendrier: "calendar"
        case .compte: "person.crop.circle"
        }
    }
}

/// Racine de l'interface : la barre d'onglets. Equivalent de `HomeActivity` + `BottomNavigationView`.
///
/// Chaque onglet garde son etat quand on change d'onglet (comme le add/hide/show d'Android).
///
/// Ecart assume avec Android (barre pleine `blue_app`, icones blanches) : sur iOS 26 et plus, la
/// barre d'onglets est une capsule en verre qui ignore la couleur de fond, et du blanc dessus serait
/// illisible. On garde la barre systeme et on teinte l'onglet actif en `blue_app`.
struct ContentView: View {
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
        case .pourToi: PourToiEcran()
        case .decouvrir: DecouvrirView()
        case .calendrier, .compte: EcranAVenir(titre: onglet.titre)
        }
    }

}

/// Ecran provisoire d'un onglet pas encore construit.
struct EcranAVenir: View {
    let titre: String

    var body: some View {
        VStack(alignment: .leading, spacing: Espacement.m) {
            Text(titre)
                .font(Police.titre())
                .accessibilityAddTraits(.isHeader)
            Text("Cet écran arrive bientôt.")
                .font(Police.texte(15))
                .foregroundStyle(.secondary)
            Spacer()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Espacement.l)
    }
}

#Preview {
    ContentView()
}
