import Foundation

/// Source unique des tarifs premium (`SubscriptionOffers`, Android). Textes et prix identiques a
/// Android : les changer ici sans les changer la-bas desynchroniserait les deux appli.
enum OffresAbonnement {
    static let unMois = OffreAbonnement(
        cle: "30;9.90", periode: "1 MOIS", prix: "9,90 €",
        description: "Sans engagement, résiliable à tout moment")
    static let troisMois = OffreAbonnement(
        cle: "90;19.90", periode: "3 MOIS", prix: "19,90 €", equivalentMensuel: "6,63 € / mois",
        description: "Pour installer durablement tes routines à chaque cycle")
    static let douzeMois = OffreAbonnement(
        cle: "365;69.90", periode: "12 MOIS", prix: "69,90 €", equivalentMensuel: "5,82 € / mois",
        description: "La transformation complète sur une année entière", recommandee: true)
    static let aVie = OffreAbonnement(
        cle: "A vie;250.00", periode: "À VIE", prix: "250 €",
        description: "Un seul investissement pour un accès illimité et garanti à vie.")
    static let essaiGratuit = OffreAbonnement(
        cle: "free;0.00", periode: "ESSAI GRATUIT", prix: "0 €",
        description: "7 jours d'accès complet")

    static let payantes = [unMois, troisMois, douzeMois, aVie]
    /// Ordre d'affichage de l'ecran : l'essai gratuit en tete.
    static let affichees = [essaiGratuit] + payantes
    static let parDefaut = douzeMois
}
