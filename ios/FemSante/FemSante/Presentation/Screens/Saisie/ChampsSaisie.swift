import SwiftUI

/// Champ texte a contour (`TextInputLayout.OutlinedBox`, Android). `texte` vide = `nil`.
struct ChampTexte: View {
    let titre: String
    @Binding var texte: String?
    var lignesMin = 1
    var clavier: UIKeyboardType = .default

    var body: some View {
        TextField(titre, text: Binding(get: { texte ?? "" }, set: { texte = $0.isEmpty ? nil : $0 }), axis: .vertical)
            .lineLimit(lignesMin...8)
            .keyboardType(clavier)
            .font(Police.texte(16))
            .padding(12)
            .frame(minHeight: 48, alignment: .topLeading)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(hex: 0x9E9E9E), lineWidth: 1))
            .accessibilityLabel(titre)
    }
}

/// Titre de section : bleu de l'appli, gras, avec un filet jaune dessous. Android le met en jaune (`colorPrimary`), mais
/// le jaune sur blanc ne fait que 1,75 : 1 de contraste (le bleu : 4,24 : 1) ; le filet garde le lien avec la charte.
struct TitreChamp: View {
    let texte: String
    init(_ texte: String) { self.texte = texte }
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(texte).font(Police.texte(16, gras: true, relativeTo: .headline)).foregroundStyle(Color.bleuApp)
                .accessibilityAddTraits(.isHeader)
            Capsule().fill(Color.jauneApp).frame(width: 40, height: 3)
        }
    }
}
