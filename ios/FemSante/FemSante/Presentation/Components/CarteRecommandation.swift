import SwiftUI

struct CarteRecommandation: View {
    let recommandation: Recommandation
    let ouvrir: () -> Void

    var body: some View {
        Button(action: ouvrir) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Recommandé pour toi")
                    .font(Police.texte(9))
                    .padding(.horizontal, 6).padding(.vertical, 1)
                    .background(Color.jauneApp, in: RoundedRectangle(cornerRadius: 12))
                Text(recommandation.titre)
                    .font(Police.texte(13))
                    .lineLimit(2, reservesSpace: true)
                    .multilineTextAlignment(.leading)
            }
            .foregroundStyle(.black)
            .padding(10)
            .frame(width: 150, alignment: .leading)
            .background(Color.white, in: RoundedRectangle(cornerRadius: 12))
            .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.jauneApp, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(recommandation.titre)
        .accessibilityHint("Recommandé pour toi")
    }
}
