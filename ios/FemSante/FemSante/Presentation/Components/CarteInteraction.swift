import SwiftUI

/// Une interaction medicament <-> nutriments (`item_interaction.xml`). Lecture seule.
struct CarteInteraction: View {
    let interaction: InteractionMedicament

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(interaction.medicament).font(Police.texte(15, gras: true)).foregroundStyle(Color.primary)
            Text(interaction.nutriments).font(Police.texte(14)).foregroundStyle(.secondary)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Espacement.rayonCarte).fill(Color.white)
            .shadow(color: .black.opacity(0.12), radius: 3, y: 1))
        .padding(.horizontal, 6).padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }
}
