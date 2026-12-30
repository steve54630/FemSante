import SwiftUI

/// Boutons de la charte. Equivalents des styles Android de `themes.xml` :
/// - `.principal` : `Widget.App.Button.Main` (fond `yellow_app`, texte noir gras, forme en pilule) ;
/// - `.action` : `Widget.App.Button.Action` (fond `blue_app`, texte blanc, coins de 12).
struct Bouton: View {
    enum Style { case principal, action }

    let titre: String
    var style: Style = .principal
    var icone: String?
    /// `match_parent` cote Android (ex. « Ajouter a ma liste »).
    var pleineLargeur = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if let icone { Image(systemName: icone) }
                Text(titre).font(Police.texte(16, gras: true))
            }
            .padding(.horizontal, 24)
            .frame(maxWidth: pleineLargeur ? .infinity : nil, minHeight: 40) // hauteur visuelle Material ; la zone tactile fait 48 (padding ci-dessous)
            .foregroundStyle(style == .principal ? Color.black : Color.white)
            .background(fond)
            .padding(.vertical, 4)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var fond: some View {
        switch style {
        case .principal: Capsule().fill(Color.jauneApp)
        case .action: RoundedRectangle(cornerRadius: 12).fill(Color.bleuApp)
        }
    }
}
