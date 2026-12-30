import SwiftUI

/// Lecteur video (`activity_video.xml`) : titre, cadre au ratio reel de la video, bouton PDF si la
/// video en a un. Le plein ecran est celui du lecteur systeme.
struct LecteurVideoView: View {
    let titre: String
    let lecteur: LecteurMedia
    let aPdf: Bool
    var onPdf: () -> Void = {}

    var body: some View {
        VStack(alignment: .leading, spacing: Espacement.l) {
            Text(titre).font(Police.texte(22, gras: true, relativeTo: .title2)).accessibilityAddTraits(.isHeader)
            VuePlayer(player: lecteur.player)
                .aspectRatio(lecteur.ratio ?? 16.0 / 9.0, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .background(Color.black.clipShape(RoundedRectangle(cornerRadius: 8)))
            if aPdf { Bouton(titre: "À explorer", style: .action, icone: "doc.text", action: onPdf) }
            Spacer(minLength: 0)
        }
        .padding(Espacement.l)
    }
}
