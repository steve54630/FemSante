import PDFKit
import SwiftUI

/// Affiche un PDF avec PDFKit : pages en defilement vertical continu, mises a la largeur de l'ecran,
/// sur fond blanc (`PdfActivity`, Android). PDFKit ajoute le zoom, que la version Android n'a pas.
struct VuePdf: UIViewRepresentable {
    let document: PDFDocument

    func makeUIView(context: Context) -> PDFView {
        let vue = PDFView()
        vue.displayMode = .singlePageContinuous
        vue.displayDirection = .vertical
        vue.autoScales = true
        vue.backgroundColor = .white
        vue.pageBreakMargins = UIEdgeInsets(top: 0, left: 0, bottom: 8, right: 0)
        vue.document = document
        return vue
    }

    func updateUIView(_ vue: PDFView, context: Context) {}
}
