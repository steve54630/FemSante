import SwiftUI
import UIKit

/// Photo d'une recette : `recette_<id>.jpg` (reduite par la build phase a partir des images d'Android).
/// Photo absente : icone orange sur fond `day_medium`, comme le repli d'Android.
struct PhotoRecette: View {
    let id: String

    var body: some View {
        ZStack {
            Color.jourMoyen
            if let image = Self.image(id: id) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "photo")
                    .font(.system(size: 32))
                    .foregroundStyle(Color.orangeApp)
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }

    private static let cache = NSCache<NSString, UIImage>()

    private static func image(id: String) -> UIImage? {
        if let connue = cache.object(forKey: id as NSString) { return connue }
        guard let chemin = Bundle.main.path(forResource: "recette_\(id)", ofType: "jpg"),
              let image = UIImage(contentsOfFile: chemin) else { return nil }
        cache.setObject(image, forKey: id as NSString)
        return image
    }
}
