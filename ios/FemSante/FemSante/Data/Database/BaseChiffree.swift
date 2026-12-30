import Foundation
import SQLCipher

enum ErreurBase: Error, Equatable {
    /// SQLCipher n'est pas actif (SQLite du systeme charge a la place) : on refuse d'ecrire des donnees
    /// de sante dans un fichier qui ne serait pas chiffre.
    case chiffrementAbsent
    /// Mauvaise cle, ou fichier qui n'est pas une base chiffree.
    case cleInvalide
    case ouverture(String)
    case requete(String)
}

/// Valeur d'une colonne ou d'un parametre.
enum ValeurSQL: Equatable {
    case entier(Int64)
    case reel(Double)
    case texte(String)
    case nul

    init(_ texte: String?) { self = texte.map(ValeurSQL.texte) ?? .nul }
    init(_ reel: Double?) { self = reel.map(ValeurSQL.reel) ?? .nul }
    init(_ booleen: Bool) { self = .entier(booleen ? 1 : 0) }
}

typealias LigneSQL = [String: ValeurSQL]

/// Base SQLite **chiffree** par SQLCipher (AES-256). Fine surcouche de l'API C : ouverture avec la cle,
/// verification que le chiffrement est reellement actif, requetes preparees, transactions.
///
/// Les appels sont synchrones : les volumes sont minuscules (un mois de cycle, une saisie de journal).
final class BaseChiffree {
    private var db: OpaquePointer?
    let chemin: String

    /// - Parameter cle: 32 octets (256 bits). Utilisee telle quelle (« raw key »), pas de derivation
    ///   par mot de passe : la cle est aleatoire et vit dans le Trousseau.
    init(chemin: String, cle: Data) throws {
        self.chemin = chemin
        let options = SQLITE_OPEN_READWRITE | SQLITE_OPEN_CREATE | SQLITE_OPEN_FULLMUTEX
        guard sqlite3_open_v2(chemin, &db, options, nil) == SQLITE_OK else {
            let message = db.map { String(cString: sqlite3_errmsg($0)) } ?? "ouverture impossible"
            sqlite3_close(db)
            throw ErreurBase.ouverture(message)
        }
        do {
            let hex = cle.map { String(format: "%02x", $0) }.joined()
            try executer("PRAGMA key = \"x'\(hex)'\";")
            // 1) Le chiffrement est-il actif ? `cipher_version` est vide avec le SQLite du systeme.
            guard let version = try lignes("PRAGMA cipher_version;").first?.values.first,
                  case .texte(let v) = version, !v.isEmpty else { throw ErreurBase.chiffrementAbsent }
            // 2) La cle est-elle la bonne ? Lire le schema echoue sinon.
            do { _ = try lignes("SELECT count(*) FROM sqlite_master;") } catch { throw ErreurBase.cleInvalide }
            try executer("PRAGMA foreign_keys = ON;")
        } catch {
            sqlite3_close(db)
            db = nil
            throw error
        }
    }

    deinit { sqlite3_close(db) }

    // MARK: - Requetes

    func executer(_ sql: String) throws {
        var erreur: UnsafeMutablePointer<CChar>?
        guard sqlite3_exec(db, sql, nil, nil, &erreur) == SQLITE_OK else {
            let message = erreur.map { String(cString: $0) } ?? "erreur SQL"
            sqlite3_free(erreur)
            throw ErreurBase.requete(message)
        }
    }

    /// Execute une ecriture et renvoie le nombre de lignes touchees.
    @discardableResult
    func modifier(_ sql: String, _ parametres: [ValeurSQL] = []) throws -> Int {
        let st = try preparer(sql, parametres)
        defer { sqlite3_finalize(st) }
        let code = sqlite3_step(st)
        guard code == SQLITE_DONE || code == SQLITE_ROW else { throw ErreurBase.requete(messageErreur) }
        return Int(sqlite3_changes(db))
    }

    var derniereLigneInseree: Int64 { sqlite3_last_insert_rowid(db) }

    func lignes(_ sql: String, _ parametres: [ValeurSQL] = []) throws -> [LigneSQL] {
        let st = try preparer(sql, parametres)
        defer { sqlite3_finalize(st) }
        var resultat: [LigneSQL] = []
        while true {
            let code = sqlite3_step(st)
            if code == SQLITE_DONE { break }
            guard code == SQLITE_ROW else { throw ErreurBase.requete(messageErreur) }
            var ligne: LigneSQL = [:]
            for i in 0..<sqlite3_column_count(st) {
                let nom = String(cString: sqlite3_column_name(st, i))
                switch sqlite3_column_type(st, i) {
                case SQLITE_INTEGER: ligne[nom] = .entier(sqlite3_column_int64(st, i))
                case SQLITE_FLOAT: ligne[nom] = .reel(sqlite3_column_double(st, i))
                case SQLITE_TEXT: ligne[nom] = .texte(String(cString: sqlite3_column_text(st, i)))
                default: ligne[nom] = .nul
                }
            }
            resultat.append(ligne)
        }
        return resultat
    }

    /// Tout ou rien : une erreur dans `travail` annule les ecritures deja faites.
    func transaction<T>(_ travail: () throws -> T) throws -> T {
        try executer("BEGIN IMMEDIATE;")
        do {
            let resultat = try travail()
            try executer("COMMIT;")
            return resultat
        } catch {
            try? executer("ROLLBACK;")
            throw error
        }
    }

    /// `PRAGMA user_version` : numero de la derniere migration appliquee (voir `MigrationsBase`).
    var versionSchema: Int {
        get { (try? lignes("PRAGMA user_version;").first?["user_version"]).flatMap { if case .entier(let v) = $0 { Int(v) } else { nil } } ?? 0 }
        set { try? executer("PRAGMA user_version = \(newValue);") }
    }

    // MARK: - Interne

    private var messageErreur: String { db.map { String(cString: sqlite3_errmsg($0)) } ?? "base fermee" }

    private func preparer(_ sql: String, _ parametres: [ValeurSQL]) throws -> OpaquePointer? {
        var st: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &st, nil) == SQLITE_OK else { throw ErreurBase.requete(messageErreur) }
        let copie = unsafeBitCast(-1, to: sqlite3_destructor_type.self) // SQLITE_TRANSIENT
        for (i, valeur) in parametres.enumerated() {
            let index = Int32(i + 1)
            switch valeur {
            case .entier(let v): sqlite3_bind_int64(st, index, v)
            case .reel(let v): sqlite3_bind_double(st, index, v)
            case .texte(let v): sqlite3_bind_text(st, index, v, -1, copie)
            case .nul: sqlite3_bind_null(st, index)
            }
        }
        return st
    }
}

extension ValeurSQL {
    var entier: Int64? { if case .entier(let v) = self { v } else { nil } }
    var reel: Double? { switch self { case .reel(let v): v; case .entier(let v): Double(v); default: nil } }
    var texte: String? { if case .texte(let v) = self { v } else { nil } }
}
