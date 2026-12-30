import SwiftUI

/// Carte d'une recette (`item_recipe_card.xml`) : photo de 120 pt, cadenas si premium sans acces,
/// titre sur 2 lignes max, « 22 min · Entree ».
struct CarteRecette: View {
    let recette: Recette
    let verrouillee: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .topTrailing) {
                    Color.clear.frame(height: 120)
                        .overlay { PhotoRecette(id: recette.id) }
                        .clipped()
                    if verrouillee {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.primary)
                            .padding(6)
                            .accessibilityLabel("Contenu premium")
                    }
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(recette.titre)
                        .font(Police.texte(14, gras: true))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, minHeight: 36, alignment: .topLeading) // 2 lignes : cartes alignees
                    Text(recette.ligneMeta)
                        .font(Police.texte(12))
                        .foregroundStyle(.secondary)
                }
                .padding(10)
            }
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: Espacement.rayonCarte))
            .background(RoundedRectangle(cornerRadius: Espacement.rayonCarte).fill(Color.white)
                .shadow(color: .black.opacity(0.12), radius: 3, y: 1))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(verrouillee ? "Contenu premium" : "")
    }
}
