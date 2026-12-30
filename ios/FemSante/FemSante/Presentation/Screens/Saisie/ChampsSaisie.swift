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

/// Titre de section en jaune de l'appli, gras (`textColor = colorPrimary`, Android).
struct TitreChamp: View {
    let texte: String
    init(_ texte: String) { self.texte = texte }
    var body: some View {
        Text(texte).font(Police.texte(16, gras: true, relativeTo: .headline)).foregroundStyle(Color.jauneApp)
            .accessibilityAddTraits(.isHeader)
    }
}
