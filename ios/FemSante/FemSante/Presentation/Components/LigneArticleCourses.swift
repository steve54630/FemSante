import SwiftUI

/// Ligne ingredient : case a cocher (nom barre si pris) + quantites agregees. Toute la ligne bascule
/// la case, pas seulement la case elle-meme (`itemRow`, Android).
struct LigneArticleCourses: View {
    let article: ArticleCourses
    let estCoche: Bool
    let onBasculer: () -> Void

    var body: some View {
        Button(action: onBasculer) {
            HStack(spacing: 12) {
                Image(systemName: estCoche ? "checkmark.square.fill" : "square")
                    .font(.system(size: 22))
                    .foregroundStyle(estCoche ? Color.bleuApp : Color.secondary)
                Text(article.nom)
                    .font(Police.texte(14))
                    .strikethrough(estCoche)
                    .foregroundStyle(estCoche ? Color.texteListeAttenue : Color.texteListe)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text(article.quantites.joined(separator: " · "))
                    .font(Police.texte(13))
                    .foregroundStyle(Color.texteListeAttenue)
            }
            .frame(minHeight: 48)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(estCoche ? .isSelected : [])
    }
}
