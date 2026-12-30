import SwiftUI

/// Carte de la liste de la Boite a outils (`item_toolbox_tool.xml`) : titre en gras, description sur
/// trois lignes au plus. Sert aux fiches et au lien du lexique des plantes.
struct CarteNaturo: View {
    let titre: String
    let description: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 2) {
                Text(titre).font(Police.texte(16, gras: true)).foregroundStyle(Color.primary)
                Text(description).font(Police.texte(13)).foregroundStyle(.secondary).lineLimit(3)
            }
            .frame(maxWidth: .infinity, minHeight: 48, alignment: .leading)
            .padding(14)
            .background(RoundedRectangle(cornerRadius: Espacement.rayonCarte).fill(Color.white)
                .shadow(color: .black.opacity(0.12), radius: 3, y: 1))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 6).padding(.vertical, 6)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}

/// En-tete de section : pictogramme et libelle de categorie (`item_toolbox_header.xml`).
struct EnteteSectionNaturo: View {
    let categorie: CategorieNaturo

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: categorie.symbole).font(.system(size: 20)).foregroundStyle(Color.bleuApp)
                .accessibilityHidden(true)
            Text(categorie.libelle).font(Police.texte(18, gras: true, relativeTo: .headline)).foregroundStyle(Color.bleuApp)
                .accessibilityAddTraits(.isHeader)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16).padding(.top, 20).padding(.bottom, 4)
    }
}
