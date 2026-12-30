import SwiftUI

struct GesteDuJourCarte: View {
    let recommandation: Recommandation
    let ouvrir: () -> Void

    var body: some View {
        Carte {
            VStack(alignment: .leading, spacing: Espacement.s) {
                Text("Ton geste du jour")
                    .font(Police.texte(12, gras: true))
                    .foregroundStyle(Color.orangeApp)
                VStack(alignment: .leading, spacing: 0) {
                    Text("Aujourd'hui, tu pourrais essayer :").font(Police.texte(14))
                    Text(recommandation.titre).font(Police.texte(18, gras: true))
                }
                Bouton(titre: "Découvrir", style: .action, icone: "play.fill", action: ouvrir)
                    .padding(.top, Espacement.xs)
                    .accessibilityLabel("Découvrir \(recommandation.titre)")
            }
        }
    }
}
