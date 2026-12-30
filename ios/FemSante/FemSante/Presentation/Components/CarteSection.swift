import SwiftUI

/// Carte de section d'une fiche : titre bleu en capitales, filet, contenu
/// (`SummarySectionTitle` / `SummaryDivider`, Android). Partagee par les fiches recette et micronutriment.
struct CarteSection<Contenu: View>: View {
    let titre: String
    var fond: Color = .white
    @ViewBuilder var contenu: Contenu

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(titre.uppercased())
                .font(Police.texte(14, gras: true)).foregroundStyle(Color.bleuApp)
                .accessibilityAddTraits(.isHeader)
            Rectangle().fill(Color(hex: 0xE0E0E0)).frame(height: 1).padding(.top, 6).padding(.bottom, 10)
            contenu
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Espacement.rayonCarte).fill(fond)
            .shadow(color: .black.opacity(0.1), radius: 3, y: 1))
    }
}
