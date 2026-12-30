import SwiftUI

struct AutresRecommandations: View {
    let recommandations: [Recommandation]
    let onOuvrir: (Recommandation) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Espacement.s) {
            Text("Recommandé pour toi")
                .font(Police.texte(16, gras: true))
                .foregroundStyle(Color.jauneApp)
                .padding(.top, 20)
                .accessibilityAddTraits(.isHeader)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    ForEach(recommandations) { reco in
                        CarteRecommandation(recommandation: reco) { onOuvrir(reco) }
                    }
                }
                .padding(.vertical, Espacement.xs)
            }
        }
    }
}
