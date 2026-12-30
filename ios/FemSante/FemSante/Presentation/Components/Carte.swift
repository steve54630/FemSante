import SwiftUI

struct Carte<Contenu: View>: View {
    @ViewBuilder var contenu: Contenu
    var body: some View {
        contenu
            .padding(Espacement.l)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: Espacement.rayonCarte))
            .shadow(color: .black.opacity(0.12), radius: 2, y: 1)
    }
}
