import Foundation
import Observation

/// Etat de l'ecran d'annonce premium (`PremiumUpsellActivity`, Android) : offre choisie (la
/// recommandee au depart) et libelle du bouton. Le paiement lui-meme est injecte (`continuer`) :
/// il n'est pas encore branche sur iOS.
@MainActor @Observable
final class PremiumViewModel {
    let offres: [OffreAbonnement]
    private(set) var offreChoisie: OffreAbonnement
    private let continuer: (OffreAbonnement) -> Void

    init(offres: [OffreAbonnement] = OffresAbonnement.affichees,
         choixInitial: OffreAbonnement = OffresAbonnement.parDefaut,
         continuer: @escaping (OffreAbonnement) -> Void = { _ in }) {
        self.offres = offres
        offreChoisie = choixInitial
        self.continuer = continuer
    }

    func choisir(_ offre: OffreAbonnement) { offreChoisie = offre }

    func estChoisie(_ offre: OffreAbonnement) -> Bool { offre.cle == offreChoisie.cle }

    /// « Activer l'essai gratuit » si l'essai est choisi, sinon « Continuer vers le paiement ».
    var libelleBouton: String {
        offreChoisie.estEssaiGratuit ? "Activer l'essai gratuit" : "Continuer vers le paiement"
    }

    func valider() { continuer(offreChoisie) }
}
