import SwiftUI

/// Annonce « ton suivi a ete remis a zero » : la base chiffree d'avant n'est plus lisible sur cet appareil (cle
/// perdue apres un changement de telephone ou une restauration). Sans elle, la personne verrait un calendrier vide
/// sans comprendre. Cet ecran n'existe pas sur Android (voir `docs/passation-ios.md`).
struct BaseReinitialiseeView: View {
    var onComprendre: () -> Void

    static let titre = "Ton suivi repart de zéro"
    static let explication = "Tes anciennes données (journal, cycle, mesures) ne peuvent plus être lues sur cet appareil. Cela peut arriver après un changement de téléphone ou une restauration."
    static let rassurance = "Ce n'est pas de ta faute. Tes données restent uniquement sur ton téléphone et ne sont jamais envoyées à nos serveurs : nous ne pouvons donc pas les récupérer. Tu peux recommencer ton suivi dès maintenant."

    var body: some View {
        VStack(alignment: .leading, spacing: Espacement.m) {
            Image(systemName: "arrow.counterclockwise.circle")
                .font(.system(size: 44)).foregroundStyle(Color.bleuApp)
                .accessibilityHidden(true)
            Text(Self.titre).font(Police.titre(32)).minimumScaleFactor(0.7).accessibilityAddTraits(.isHeader)
            Text(Self.explication).font(Police.texte(16))
            Text(Self.rassurance).font(Police.texte(16)).foregroundStyle(Color(white: 0.3)) // lisible : le gris systeme est trop pale
            Spacer(minLength: Espacement.m)
            Bouton(titre: "J'ai compris", pleineLargeur: true, action: onComprendre)
        }
        .padding(Espacement.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white)
        .presentationDetents([.medium, .large])
        .interactiveDismissDisabled() // on ne la rate pas d'un geste : un bouton explicite
    }
}
