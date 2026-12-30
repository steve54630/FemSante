import SwiftUI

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
    EcranAVenir(titre: "Bientôt")
}
