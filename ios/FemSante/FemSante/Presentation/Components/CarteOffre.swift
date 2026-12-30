import SwiftUI

/// Carte d'une offre (`item_subscription_offer.xml`) : bordure orange quand elle est choisie.
struct CarteOffre: View {
    let offre: OffreAbonnement
    let estChoisie: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                if offre.recommandee {
                    Text("⭐ LE CHOIX RECOMMANDÉ")
                        .font(Police.texte(12, gras: true)).foregroundStyle(.white)
                        .padding(.horizontal, Espacement.s).padding(.vertical, 2)
                        .background(RoundedRectangle(cornerRadius: 12).fill(Color.jauneApp))
                        .padding(.bottom, Espacement.xs)
                }
                HStack {
                    Text(offre.periode).font(Police.texte(16, gras: true)).foregroundStyle(Color.primary)
                    Spacer()
                    Text(offre.prix).font(Police.texte(20, gras: true)).foregroundStyle(Color.orangeApp)
                }
                if let mensuel = offre.equivalentMensuel {
                    Text(mensuel).font(Police.texte(13)).foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                }
                Text(offre.description).font(Police.texte(13)).foregroundStyle(.secondary)
                    .padding(.top, Espacement.xs)
            }
            .padding(Espacement.l)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: Espacement.rayonCarte).fill(Color.white)
                .shadow(color: .black.opacity(0.12), radius: 3, y: 1))
            .overlay(RoundedRectangle(cornerRadius: Espacement.rayonCarte)
                .stroke(estChoisie ? Color.orangeApp : .clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .padding(.top, Espacement.m)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(estChoisie ? [.isButton, .isSelected] : .isButton)
    }
}
