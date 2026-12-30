import Foundation

/// Une offre d'abonnement premium (`SubscriptionOffer`, Android).
///
/// `cle` suit le format historique « duree_jours;prix_facial » (« 365;69.90 », « A vie;250.00 ») : le
/// backend et le calcul des reductions la consomment telle quelle, donc on ne la reformate pas.
struct OffreAbonnement: Equatable, Identifiable, Hashable {
    let cle: String
    let periode: String
    let prix: String
    let equivalentMensuel: String?
    let description: String
    let recommandee: Bool

    var id: String { cle }

    init(cle: String, periode: String, prix: String, equivalentMensuel: String? = nil,
         description: String, recommandee: Bool = false) {
        self.cle = cle; self.periode = periode; self.prix = prix
        self.equivalentMensuel = equivalentMensuel; self.description = description; self.recommandee = recommandee
    }

    var estEssaiGratuit: Bool { cle == OffresAbonnement.essaiGratuit.cle }
}
