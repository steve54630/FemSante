import SwiftUI
import UIKit

/// Fond decoratif de l'appli (`drawable/fond_appli`) : blanc, avec la vague bleue et le trait
/// orange en bas. Meme fichier PNG qu'Android, copie dans l'appli par la build phase.
/// Fichier absent : fond blanc, l'ecran reste lisible.
extension View {
    func fondAppli() -> some View {
        background {
            Group {
                if let image = FondAppli.image {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                } else {
                    Color.white
                }
            }
            .ignoresSafeArea()
            .accessibilityHidden(true)
        }
    }
}

private enum FondAppli {
    static let image: UIImage? = Bundle.main
        .path(forResource: "fond_appli", ofType: "png")
        .flatMap { UIImage(contentsOfFile: $0) }
}
