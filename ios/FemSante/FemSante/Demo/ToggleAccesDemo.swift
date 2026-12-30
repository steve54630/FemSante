#if DEBUG
import SwiftUI

/// Interrupteur « Acces premium » du menu de demonstration (DEBUG seulement), partage par les ecrans.
struct ToggleAccesDemo: View {
    @Environment(AccesContenuStore.self) private var acces

    var body: some View {
        @Bindable var acces = acces
        Toggle("Accès premium", isOn: $acces.aAcces)
    }
}
#endif
