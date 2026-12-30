import SwiftUI
import Shared

/// Feuille d'intensite (`bottom_sheet_pain_intensity`, Android) : curseur 1 a 10, « Retirer cette zone », « Valider ».
/// La carte reste visible au-dessus : regler le curseur colore la zone en direct.
struct FeuilleIntensite: View {
    let zone: PainZone
    @Binding var niveau: Int
    let onRetirer: () -> Void
    let onValider: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Espacement.s) {
            Capsule().fill(Color(hex: 0xD0CBC0)).frame(width: 40, height: 4).frame(maxWidth: .infinity).padding(.bottom, Espacement.s)
            Text(zone.libelle ?? zone.name).font(Police.texte(18, gras: true, relativeTo: .title3)).foregroundStyle(Color.bleuApp)
                .accessibilityAddTraits(.isHeader)
            Slider(value: Binding(get: { Double(niveau) }, set: { niveau = Int($0.rounded()) }), in: 1...10, step: 1)
                .tint(Color.jauneApp)
                .accessibilityLabel("Intensité de la douleur")
                .accessibilityValue("niveau \(niveau) sur 10")
            HStack {
                Text("1 · léger"); Spacer(); Text("10 · fort")
            }
            .font(Police.texte(12, relativeTo: .caption)).foregroundStyle(.secondary)
            HStack {
                Button("Retirer cette zone", action: onRetirer)
                    .font(Police.texte(16, gras: true)).foregroundStyle(Color.bleuApp).frame(minHeight: 48)
                Spacer()
                Bouton(titre: "Valider", style: .principal, action: onValider)
            }
            .padding(.top, Espacement.m)
        }
        .padding(.horizontal, 28)
        .padding(.top, Espacement.m)
    }
}
