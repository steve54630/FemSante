import Foundation

/// Table `user` (`UserDao` / `UserRepository`, Android) : une ligne par compte connecte sur l'appareil.
/// Son `id` est le `user_id` des tables du journal et du cycle, et la suppression d'une ligne efface en
/// cascade tout le journal de cette utilisatrice.
struct UtilisateurRepository {
    let base: BaseChiffree

    /// L'identifiant du compte `login` (l'e-mail), cree au premier passage.
    func identifiant(pour login: String) throws -> String {
        if let existant = try base.lignes("SELECT id FROM `user` WHERE login = ?", [.texte(login)]).first?["id"]?.entier {
            return String(existant)
        }
        try base.modifier("INSERT INTO `user` (login) VALUES (?)", [.texte(login)])
        return String(base.derniereLigneInseree)
    }
}
