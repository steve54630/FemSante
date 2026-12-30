import Foundation

/// Adresse de l'API. Meme source qu'Android : la build phase lit `API_URL` dans
/// `appli/local.properties` (hors git) et l'ecrit dans `config.json` du bundle. Rien de secret
/// dans le depot.
enum ConfigApi {
    static func urlBase(bundle: Bundle = .main) -> URL? {
        guard let url = bundle.url(forResource: "config", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let json = (try? JSONSerialization.jsonObject(with: data)) as? [String: String],
              let adresse = json["apiURL"], !adresse.isEmpty else { return nil }
        return URL(string: adresse)
    }
}
