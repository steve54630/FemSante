#if DEBUG
import SwiftUI

/// Surcharge de l'acces premium (DEBUG seulement), partagee par les ecrans : « Reel » suit le compte
/// connecte, les deux autres forcent le resultat pour voir les cadenas ou le contenu.
struct ToggleAccesDemo: View {
    @Environment(AccesContenuStore.self) private var acces

    var body: some View {
        @Bindable var acces = acces
        Picker("Accès premium", selection: $acces.surcharge) {
            ForEach(AccesContenuStore.Surcharge.allCases) { Text($0.rawValue).tag($0) }
        }
    }
}
#endif
