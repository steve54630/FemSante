import SwiftUI

/// Carte d'une fiche micronutriment (`item_micronutrient_card.xml`) : nom, « Folates · µg », cadenas.
struct CarteMicronutriment: View {
    let fiche: Micronutriment
    let verrouillee: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(fiche.nom).font(Police.texte(16, gras: true)).foregroundStyle(Color.primary)
                    Text(fiche.ligneMeta).font(Police.texte(13)).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if verrouillee {
                    Image(systemName: "lock.fill").font(.system(size: 18)).foregroundStyle(Color.primary)
                        .accessibilityLabel("Contenu premium")
                }
            }
            .padding(14)
            .frame(minHeight: 48)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: Espacement.rayonCarte))
            .background(RoundedRectangle(cornerRadius: Espacement.rayonCarte).fill(Color.white)
                .shadow(color: .black.opacity(0.12), radius: 3, y: 1))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 6).padding(.vertical, 6)
        .accessibilityElement(children: .combine)
    }
}
