import Foundation

/// L'annonce « ton suivi a ete remis a zero » : a montrer **une fois**, meme si l'appli est fermee avant que la
/// personne l'ait vue. Le drapeau reste donc enregistre jusqu'a ce qu'elle l'acquitte. Ce n'est pas une donnee de
/// sante (un simple booleen) : les preferences suffisent, rien ne part sur le reseau.
final class AnnonceBaseReinitialisee {
    private static let cle = "annonce_base_reinitialisee_en_attente"
    private let preferences: UserDefaults

    /// - Parameter preferences: par defaut celles de l'appli, isolees sous test (`EnvironnementApp`).
    init(preferences: UserDefaults = EnvironnementApp.preferences) { self.preferences = preferences }

    /// La base a ete remplacee et la personne n'en a pas encore ete informee.
    var enAttente: Bool { preferences.bool(forKey: Self.cle) }

    /// A appeler quand l'ouverture de la base a du la remplacer. Sans effet si l'annonce attend deja.
    func signaler() { preferences.set(true, forKey: Self.cle) }

    /// La personne a lu l'annonce.
    func marquerVue() { preferences.removeObject(forKey: Self.cle) }
}
