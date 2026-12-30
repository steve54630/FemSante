import SwiftUI

struct EtatVide: View {
    var body: some View {
        VStack(spacing: Espacement.m) {
            Image(systemName: "sparkles")
                .font(Police.texte(40))
                .foregroundStyle(Color.orangeApp)
                .accessibilityHidden(true)
            Text("Rien de particulier à te proposer aujourd'hui.\nPrends soin de toi, à ton rythme 🌿")
                .font(Police.texte(15))
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
        .accessibilityElement(children: .combine)
    }
}
