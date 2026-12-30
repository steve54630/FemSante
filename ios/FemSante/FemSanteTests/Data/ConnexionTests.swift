import XCTest
@testable import FemSante

/// Connexion : lecture de la reponse de `/user/connect`, requete envoyee, session et formulaire.
/// Le Trousseau reel n'est pas teste ici (il demande une appli signee) : un stockage en memoire le remplace.
@MainActor
final class ConnexionTests: XCTestCase {

    private func json(_ texte: String) -> Data { Data(texte.utf8) }

    // MARK: - Lecture de la reponse

    func testReponseDeSuccesDonneJetonEtDroits() throws {
        let s = try ConnexionJSON.decoder(json(#"{"success":true,"token":"abc","acces":true,"A vie":false}"#), email: "a@b.fr")
        XCTAssertEqual(s.jeton, "abc")
        XCTAssertEqual(s.compte, CompteUtilisateur(email: "a@b.fr", aAccesContenu: true, aVie: false))
    }

    func testLesBooleensSontLusDeFaconTolerante() throws {
        let s = try ConnexionJSON.decoder(json(#"{"success":1,"token":"t","acces":"1","A vie":0}"#), email: "a@b.fr")
        XCTAssertTrue(s.compte.aAccesContenu)
        XCTAssertFalse(s.compte.aVie)
    }

    func testDroitsAbsentsValentGratuit() throws {
        let s = try ConnexionJSON.decoder(json(#"{"success":true,"token":"t"}"#), email: "a@b.fr")
        XCTAssertFalse(s.compte.aAccesContenu)
    }

    func testRefusDuServeurPorteSonMessage() {
        XCTAssertThrowsError(try ConnexionJSON.decoder(json(#"{"success":false,"error":"Identifiants invalides"}"#), email: "x")) {
            XCTAssertEqual($0 as? ErreurConnexion, ErreurConnexion(message: "Identifiants invalides"))
        }
    }

    func testReponseSansJetonOuIllisibleEstRefusee() {
        XCTAssertThrowsError(try ConnexionJSON.decoder(json(#"{"success":true}"#), email: "x"))
        XCTAssertThrowsError(try ConnexionJSON.decoder(json("pas du json"), email: "x"))
    }

    func testMessagesDErreurHTTP() {
        XCTAssertEqual(ConnexionJSON.messageErreur(statut: 429, data: nil), "Trop de tentatives, réessayez dans une minute")
        XCTAssertEqual(ConnexionJSON.messageErreur(statut: 401, data: json(#"{"error":"Mot de passe incorrect"}"#)), "Mot de passe incorrect")
        XCTAssertEqual(ConnexionJSON.messageErreur(statut: 422, data: json(#"{"errors":{"email":["Adresse invalide"]}}"#)), "Adresse invalide")
        XCTAssertNil(ConnexionJSON.messageErreur(statut: 500, data: json("<html>")))
    }

    // MARK: - Requete

    private final class TransportFixe: TransportHTTP, @unchecked Sendable {
        var reponse: Result<(Data, Int), Error>
        private(set) var derniere: URLRequest?
        init(_ reponse: Result<(Data, Int), Error>) { self.reponse = reponse }
        func envoyer(_ requete: URLRequest) async throws -> (Data, Int) { derniere = requete; return try reponse.get() }
    }

    func testLaRequeteVisePostUserConnectAvecAcceptJSON() async throws {
        let transport = TransportFixe(.success((json(#"{"success":true,"token":"t"}"#), 200)))
        let depot = ConnexionRepository(urlBase: URL(string: "https://exemple.test/api"), transport: transport)
        _ = try await depot.connecter(email: "a@b.fr", motDePasse: "secret")
        let requete = try XCTUnwrap(transport.derniere)
        XCTAssertEqual(requete.url?.absoluteString, "https://exemple.test/api/user/connect")
        XCTAssertEqual(requete.httpMethod, "POST")
        XCTAssertEqual(requete.value(forHTTPHeaderField: "Accept"), "application/json")
        let corps = try XCTUnwrap(requete.httpBody.flatMap { try? JSONSerialization.jsonObject(with: $0) as? [String: String] })
        XCTAssertEqual(corps, ["email": "a@b.fr", "password": "secret"])
    }

    func testUneErreurHTTPRemonteLeMessageDuServeur() async {
        let transport = TransportFixe(.success((json(#"{"error":"Abonnement expiré"}"#), 403)))
        let depot = ConnexionRepository(urlBase: URL(string: "https://exemple.test"), transport: transport)
        do { _ = try await depot.connecter(email: "a", motDePasse: "b"); XCTFail("devait echouer") }
        catch { XCTAssertEqual(error as? ErreurConnexion, ErreurConnexion(message: "Abonnement expiré")) }
    }

    func testReseauCoupeEtAdresseAbsente() async {
        let coupe = ConnexionRepository(urlBase: URL(string: "https://exemple.test"),
                                        transport: TransportFixe(.failure(URLError(.notConnectedToInternet))))
        do { _ = try await coupe.connecter(email: "a", motDePasse: "b"); XCTFail() }
        catch { XCTAssertEqual((error as? ErreurConnexion)?.message, "Erreur de connexion au serveur") }

        let sansAdresse = ConnexionRepository(urlBase: nil, transport: TransportFixe(.failure(URLError(.badURL))))
        do { _ = try await sansAdresse.connecter(email: "a", motDePasse: "b"); XCTFail() }
        catch { XCTAssertEqual((error as? ErreurConnexion)?.message, "Adresse du serveur non configurée") }
    }

    // MARK: - Session

    private final class StockageMemoire: StockageSession {
        var contenu: SessionUtilisateur?
        func lire() -> SessionUtilisateur? { contenu }
        func ecrire(_ session: SessionUtilisateur) { contenu = session }
        func effacer() { contenu = nil }
    }

    private struct ServiceFixe: ServiceConnexion {
        let resultat: Result<SessionUtilisateur, ErreurConnexion>
        func connecter(email: String, motDePasse: String) async throws -> SessionUtilisateur { try resultat.get() }
    }

    private func session(aAcces: Bool) -> SessionUtilisateur {
        SessionUtilisateur(jeton: "t", compte: CompteUtilisateur(email: "a@b.fr", aAccesContenu: aAcces, aVie: false))
    }

    func testConnecterFixeLAccesEtMemoriseLaSession() async throws {
        let acces = AccesContenuStore(), stockage = StockageMemoire()
        let store = SessionStore(service: ServiceFixe(resultat: .success(session(aAcces: true))), stockage: stockage, acces: acces)
        XCTAssertFalse(acces.aAcces)
        try await store.connecter(email: "a@b.fr", motDePasse: "x")
        XCTAssertTrue(acces.aAcces)
        XCTAssertEqual(stockage.contenu?.jeton, "t")
        XCTAssertEqual(store.compte?.email, "a@b.fr")
    }

    func testDeconnecterRetireLAccesEtEffaceLeStockage() async throws {
        let acces = AccesContenuStore(), stockage = StockageMemoire()
        let store = SessionStore(service: ServiceFixe(resultat: .success(session(aAcces: true))), stockage: stockage, acces: acces)
        try await store.connecter(email: "a@b.fr", motDePasse: "x")
        store.deconnecter()
        XCTAssertFalse(acces.aAcces)
        XCTAssertNil(stockage.contenu)
        XCTAssertNil(store.compte)
    }

    func testLaSessionEstReprisePAuLancement() {
        let acces = AccesContenuStore(), stockage = StockageMemoire()
        stockage.contenu = session(aAcces: true)
        let store = SessionStore(service: ServiceFixe(resultat: .failure(ErreurConnexion(message: "-"))), stockage: stockage, acces: acces)
        XCTAssertEqual(store.compte?.email, "a@b.fr")
        XCTAssertTrue(acces.aAcces)
    }

    func testUnEchecNeChangeNiLaSessionNiLAcces() async {
        let acces = AccesContenuStore(), stockage = StockageMemoire()
        let store = SessionStore(service: ServiceFixe(resultat: .failure(ErreurConnexion(message: "Non"))), stockage: stockage, acces: acces)
        do { try await store.connecter(email: "a", motDePasse: "b"); XCTFail() } catch {}
        XCTAssertNil(store.compte); XCTAssertNil(stockage.contenu); XCTAssertFalse(acces.aAcces)
    }

    // MARK: - Formulaire

    func testChampsVidesAfficheLeMessageAndroid() async {
        let vm = ConnexionViewModel(session: SessionStore(service: ServiceFixe(resultat: .success(session(aAcces: false))),
                                                          stockage: StockageMemoire(), acces: AccesContenuStore()))
        vm.email = "  "; vm.motDePasse = "x"
        await vm.seConnecter()
        XCTAssertEqual(vm.erreur, "Veuillez saisir les champs demandés")
    }

    func testLeMessageDuServeurEstAfficheEtLeSuccesVideLeMotDePasse() async {
        let echec = ConnexionViewModel(session: SessionStore(service: ServiceFixe(resultat: .failure(ErreurConnexion(message: "Identifiants invalides"))),
                                                             stockage: StockageMemoire(), acces: AccesContenuStore()))
        echec.email = "a@b.fr"; echec.motDePasse = "x"
        await echec.seConnecter()
        XCTAssertEqual(echec.erreur, "Identifiants invalides")
        XCTAssertFalse(echec.enCours)

        let succes = ConnexionViewModel(session: SessionStore(service: ServiceFixe(resultat: .success(session(aAcces: false))),
                                                              stockage: StockageMemoire(), acces: AccesContenuStore()))
        succes.email = "a@b.fr"; succes.motDePasse = "x"
        await succes.seConnecter()
        XCTAssertNil(succes.erreur)
        XCTAssertEqual(succes.motDePasse, "")
    }

    // MARK: - Surcharge DEBUG

    func testLaSurchargeForceOuRetireLAcces() {
        let acces = AccesContenuStore(aAcces: true)
        acces.surcharge = .sansAcces
        XCTAssertFalse(acces.aAcces)
        acces.surcharge = .reel
        XCTAssertTrue(acces.aAcces)
        acces.accesCompte = false
        acces.surcharge = .avecAcces
        XCTAssertTrue(acces.aAcces)
    }
}
