import SwiftUI

/// Carte d'une ligne de Ressources (`item_resource_card.xml`) : icone dans la couleur primaire + titre en gras.
struct CarteRessource: View {
    let ligne: LigneRessource
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Espacement.m) {
                Image(systemName: ligne.icone)
                    .font(.system(size: 22))
                    .foregroundStyle(Color.jauneApp)
                    .frame(width: 24)
                    .accessibilityHidden(true)
                Text(ligne.titre)
                    .font(Police.texte(16, gras: true))
                    .foregroundStyle(Color.primary)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(14)
            .frame(minHeight: 48)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: Espacement.rayonCarte))
            .background(RoundedRectangle(cornerRadius: Espacement.rayonCarte).fill(Color.white)
                .shadow(color: .black.opacity(0.12), radius: 3, y: 1))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 6).padding(.vertical, Espacement.xs)
    }
}
