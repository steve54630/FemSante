import PDFKit
import SwiftUI

/// Lecteur d'une fiche PDF embarquee (`PdfActivity`, Android). Fichier absent : « Document
/// introuvable » ; fichier illisible : « Impossible d'afficher le document ».
struct LecteurPdfView: View {
    let titre: String
    let url: URL?

    var body: some View {
        Group {
            if let url {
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
        Text(texte).font(Police.texte(16)).foregroundStyle(.secondary).padding(32)
    }
}
