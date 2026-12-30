import Foundation

/// Ou mene une recommandation de « Pour toi » (`RecommendationLauncher`, Android), sans rien ouvrir : pure et testable.
///
/// Meme regles qu'Android :
/// - PDF dont l'id finit par `.pdf` : la fiche PDF ; sinon (« breakfast », « entries »…) le tag vise une categorie de
///   repas, pas un fichier : on ouvre le module Nutrition ;
/// - video et audio : le contenu du catalogue `media.json` portant ce titre ;
/// - boite a outils : la fiche naturo portant cet id.
enum DestinationRecommandation: Hashable {
    case pdf(nomFichier: String)
    case media(ContenuMedia)
    case fiche(FicheNaturo)
    case nutrition

    /// `nil` si le catalogue ne connait pas ce contenu : l'ecran ne fait rien plutot que d'afficher une erreur.
    static func pour(_ reco: Recommandation, medias: [ContenuMedia], fiches: [FicheNaturo]) -> DestinationRecommandation? {
        switch reco.type {
        case .pdf:
            return reco.id.hasSuffix(".pdf") ? .pdf(nomFichier: reco.id) : .nutrition
        case .video:
            return medias.first { $0.type == .video && $0.titre == reco.id }.map(DestinationRecommandation.media)
        case .audio:
            return medias.first { $0.type == .audio && $0.titre == reco.id }.map(DestinationRecommandation.media)
        case .toolbox:
            return fiches.first { $0.id == reco.id }.map(DestinationRecommandation.fiche)
        }
    }
}
