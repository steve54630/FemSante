import PDFKit
import SwiftUI

/// Lecteur d'une fiche PDF embarquee (`PdfActivity`, Android). Fichier absent : « Document
/// introuvable » ; fichier illisible : « Impossible d'afficher le document ».
struct LecteurPdfView: View {
    let titre: String
    let url: URL?

    @State private var enregistrement = EtatEnregistrementEcran()

    var body: some View {
        Group {
            if enregistrement.estEnregistre {
                // Equivalent iOS de FLAG_SECURE : on ne peut pas bloquer une capture fixe, seulement masquer
                // le document pendant un enregistrement ou une recopie de l'ecran.
                message("Le document est masqué pendant l'enregistrement de l'écran.")
            } else if let url {
                if let document = PDFDocument(url: url) {
                    VuePdf(document: document).ignoresSafeArea(edges: .bottom)
                } else {
                    message("Impossible d'afficher le document")
                }
            } else {
                message("Document introuvable")
            }
        }
        .navigationTitle(titre)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar) // comme l'activite Android : pas de barre du bas
    }

    private func message(_ texte: String) -> some View {
        Text(texte).font(Police.texte(16)).foregroundStyle(.secondary).multilineTextAlignment(.center).padding(32)
    }
}
