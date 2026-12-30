import SwiftUI

struct BandeauIncitatif: View {
    let action: () -> Void

    var body: some View {
        VStack(alignment: .trailing, spacing: Espacement.s) {
            Text("Pour des recommandations plus personnalisées, renseigne ton ressenti du jour dans ton journal.")
                .font(Police.texte(13))
                .frame(maxWidth: .infinity, alignment: .leading)
            Bouton(titre: "Remplir mon journal", action: action)
        }
        .padding(Espacement.m)
        .background(Color(.systemBackground), in: RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.bleuApp, lineWidth: 1))
        .padding(.top, Espacement.s)
    }
}
