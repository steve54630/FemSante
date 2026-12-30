import SwiftUI

/// Carte d'un contenu (`item_media_card.xml`) : bandeau colore avec icone (et cadenas si premium
/// sans acces), titre sur deux lignes, theme.
struct CarteMedia: View {
    let contenu: ContenuMedia
    let verrouille: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .topTrailing) {
                    contenu.categorie.teinte
                    Image(systemName: contenu.type == .video ? "play.fill" : "headphones")
                        .font(.system(size: 26)).foregroundStyle(Color.primary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    if verrouille {
                        Image(systemName: "lock.fill").font(.system(size: 16)).foregroundStyle(Color.primary)
                            .padding(6).accessibilityLabel("Contenu premium")
                    }
                }
                .frame(height: 82)

                VStack(alignment: .leading, spacing: 3) {
                    Text(contenu.titre).font(Police.texte(14, gras: true)).foregroundStyle(Color.primary)
                        .lineLimit(2).multilineTextAlignment(.leading)
                    Text(contenu.categorie.libelle).font(Police.texte(12)).foregroundStyle(.secondary)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: Espacement.rayonCarte))
            .background(RoundedRectangle(cornerRadius: Espacement.rayonCarte).fill(Color.white)
                .shadow(color: .black.opacity(0.12), radius: 3, y: 1))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(contenu.type == .video ? "Regarder la vidéo" : "Écouter l'audio")
    }
}

private extension CategorieMedia {
    /// Teinte douce du bandeau de chaque theme (`MediaCategoryUi.headerColor`, Android).
    var teinte: Color {
        switch self {
        case .artTherapie, .fitness: .jourMoyen
        case .sophrologie, .yoga: .jourBon
        case .meditation, .pilates: .bleuDoux
        case .hypnose: .jauneDoux
        case .emotions: .jourMauvais
        }
    }
}
