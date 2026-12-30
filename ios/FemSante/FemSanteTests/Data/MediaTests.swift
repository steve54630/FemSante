import XCTest
@testable import FemSante

/// Miroir de `MediaJsonParsingTest` et `MediaFilterTest` (Android), plus le flux et les messages
/// d'erreur de lecture. `media_sample.json` est une copie du fixture d'Android.
@MainActor
final class MediaTests: XCTestCase {

    private func echantillon() throws -> [ContenuMedia] {
        let url = try XCTUnwrap(Bundle(for: Self.self).url(forResource: "media_sample", withExtension: "json"))
        return try MediaJSON.decoder(Data(contentsOf: url))
    }
    private func tete() throws -> [ContenuMedia] { try echantillon().filter { $0.module == .tete } }
    private func corps() throws -> [ContenuMedia] { try echantillon().filter { $0.module == .corps } }

    // MARK: - Lecture du catalogue

    func testToutesLesEntreesDuFixtureSontLues() throws {
        XCTAssertEqual(try echantillon().count, 6)
        XCTAssertEqual(try tete().count, 4)
        XCTAssertEqual(try corps().count, 2)
    }

    func testLePdfVautFauxParDefautEtVraiQuandPresent() throws {
        let avecPdf = try echantillon().filter(\.aPdf)
        XCTAssertEqual(avecPdf.count, 1)
        XCTAssertEqual(avecPdf.first?.categorie, .artTherapie)
        XCTAssertEqual(avecPdf.first?.nomPdf, "Sample Art vidéo.pdf")
    }

    func testUneEntreeInvalideEstIgnoree() throws {
        let json = #"[{"title":"A","type":"VIDEO","category":"YOGA","module":"CORPS"},{"title":"B","type":"VIDEO","category":"INCONNU","module":"CORPS"},{"type":"AUDIO","category":"YOGA","module":"CORPS"}]"#
        let lus = try MediaJSON.decoder(Data(json.utf8))
        XCTAssertEqual(lus.map(\.titre), ["A"])
        XCTAssertFalse(lus[0].estPremium) // premium absent = gratuit, comme Android
    }

    func testJSONVideOuIllisibleDonneUnCatalogueVide() throws {
        XCTAssertEqual(try MediaJSON.decoder(Data()), [])
        XCTAssertEqual(MediaJSON.decoderOuVide(nil), [])
        XCTAssertEqual(MediaJSON.decoderOuVide(Data("pas du json".utf8)), [])
    }

    // MARK: - Filtre

    func testFiltreParType() throws {
        XCTAssertEqual(FiltreMedia.filtrer(try tete(), type: .video, categorie: nil).count, 2)
        XCTAssertEqual(FiltreMedia.filtrer(try tete(), type: .audio, categorie: nil).count, 2)
    }

    func testLesThemesProposesDependentDuType() throws {
        XCTAssertEqual(FiltreMedia.categories(de: try tete(), type: .video), [.artTherapie, .sophrologie])
        XCTAssertEqual(FiltreMedia.categories(de: try tete(), type: .audio), [.sophrologie, .meditation])
        XCTAssertEqual(FiltreMedia.categories(de: try corps(), type: .video), [.yoga, .pilates])
    }

    func testFiltreParTheme() throws {
        let sophro = FiltreMedia.filtrer(try tete(), type: .video, categorie: .sophrologie)
        XCTAssertEqual(sophro.count, 1)
        XCTAssertTrue(FiltreMedia.filtrer(try tete(), type: .video, categorie: .yoga).isEmpty)
    }

    func testLeSelecteurDeTypeNExisteQuePourTete() throws {
        XCTAssertEqual(FiltreMedia.types(de: try tete()), [.video, .audio])
        XCTAssertEqual(FiltreMedia.types(de: try corps()), [.video])
    }

    // MARK: - ViewModel du module

    private struct SourceFixe: MediaSource {
        let liste: [ContenuMedia]
        func contenus(de module: ModuleMedia) -> [ContenuMedia] { liste.filter { $0.module == module } }
    }

    func testChangerDeTypeRemetLeThemeATout() throws {
        let vm = ModuleMediaViewModel(module: .tete, source: SourceFixe(liste: try echantillon()), acces: AccesContenuStore())
        vm.categorie = .sophrologie
        vm.type = .audio
        XCTAssertNil(vm.categorie)
        XCTAssertEqual(vm.contenus.count, 2)
    }

    func testLeCadenasDependDeLAccesCommun() throws {
        let acces = AccesContenuStore(aAcces: false)
        let vm = ModuleMediaViewModel(module: .tete, source: SourceFixe(liste: try echantillon()), acces: acces)
        let payant = try XCTUnwrap(vm.contenus.first { $0.titre == "Sample Sophro vidéo" })
        let gratuit = try XCTUnwrap(vm.contenus.first { $0.titre == "Sample Art vidéo" })
        XCTAssertTrue(vm.estVerrouille(payant))
        XCTAssertFalse(vm.estVerrouille(gratuit))
        acces.aAcces = true
        XCTAssertFalse(vm.estVerrouille(payant))
    }

    func testLesDonneesDeProductionSontCoherentes() {
        let depot = MediaRepository() // bundle principal = appli hote des tests
        let tous = depot.contenus(de: .tete) + depot.contenus(de: .corps)
        XCTAssertFalse(tous.isEmpty)
        XCTAssertEqual(Set(tous.map(\.id)).count, tous.count, "contenus dupliques")
        // Chaque video annoncee avec un PDF doit avoir son fichier dans l'appli (noms accentues compris).
        for contenu in tous where contenu.aPdf {
            XCTAssertNotNil(depot.urlPdf(de: contenu), "PDF manquant : \(contenu.nomPdf)")
        }
    }

    // MARK: - Flux

    private final class TransportFixe: TransportHTTP, @unchecked Sendable {
        var reponse: Result<(Data, Int), Error>
        private(set) var derniere: URLRequest?
        init(_ reponse: Result<(Data, Int), Error>) { self.reponse = reponse }
        func envoyer(_ requete: URLRequest) async throws -> (Data, Int) { derniere = requete; return try reponse.get() }
    }

    private func depot(_ reponse: Result<(Data, Int), Error>) -> (FluxRepository, TransportFixe) {
        let transport = TransportFixe(reponse)
        return (FluxRepository(urlBase: URL(string: "https://exemple.test/api"), transport: transport), transport)
    }

    func testLaRequeteDeFluxPorteLeJetonEtEncodeLeTitre() async throws {
        let (flux, transport) = depot(.success((Data(#"{"url":"https://cdn.test/a.m3u8"}"#.utf8), 200)))
        let url = try await flux.urlDeLecture(titre: "Pompage des épaules", jeton: "tok")
        XCTAssertEqual(url.absoluteString, "https://cdn.test/a.m3u8")
        let requete = try XCTUnwrap(transport.derniere)
        XCTAssertEqual(requete.httpMethod, "GET")
        XCTAssertEqual(requete.value(forHTTPHeaderField: "Authorization"), "Bearer tok")
        XCTAssertEqual(requete.value(forHTTPHeaderField: "Accept"), "application/json")
        let adresse = try XCTUnwrap(requete.url)
        XCTAssertTrue(adresse.absoluteString.hasPrefix("https://exemple.test/api/video/generate-url?video="))
        XCTAssertEqual(URLComponents(url: adresse, resolvingAgainstBaseURL: false)?.queryItems?.first?.value, "Pompage des épaules")
        XCTAssertFalse(adresse.absoluteString.contains(" "), "espaces non encodes")
    }

    func testLesErreursHTTPOntLesMessagesDAndroid() async {
        let cas: [(Int, String, Bool)] = [
            (401, "Accès refusé : votre session a expiré", true),
            (403, "Abonnement requis pour voir cette vidéo", false),
            (404, "Vidéo introuvable sur le serveur", false),
            (500, "Impossible de charger la vidéo pour le moment", false),
        ]
        for (statut, message, expiree) in cas {
            let (flux, _) = depot(.success((Data(), statut)))
            do { _ = try await flux.urlDeLecture(titre: "X", jeton: "t"); XCTFail("devait echouer (\(statut))") }
            catch { XCTAssertEqual(error as? ErreurFlux, ErreurFlux(message: message, sessionExpiree: expiree)) }
        }
    }

    func testSansJetonLaSessionEstConsidereeExpiree() async {
        let (flux, transport) = depot(.success((Data(), 200)))
        do { _ = try await flux.urlDeLecture(titre: "X", jeton: nil); XCTFail() }
        catch { XCTAssertEqual((error as? ErreurFlux)?.sessionExpiree, true) }
        XCTAssertNil(transport.derniere, "aucune requete sans jeton")
    }

    func testReponseSansUrlOuReseauCoupe() async {
        let (sansUrl, _) = depot(.success((Data(#"{"autre":1}"#.utf8), 200)))
        do { _ = try await sansUrl.urlDeLecture(titre: "X", jeton: "t"); XCTFail() }
        catch { XCTAssertEqual((error as? ErreurFlux)?.message, "Erreur technique lors de la préparation de la vidéo") }

        let (coupe, _) = depot(.failure(URLError(.notConnectedToInternet)))
        do { _ = try await coupe.urlDeLecture(titre: "X", jeton: "t"); XCTFail() }
        catch { XCTAssertEqual((error as? ErreurFlux)?.message, "Pas de connexion internet. Vérifie ton réseau et réessaie.") }
    }

    // MARK: - ViewModel de lecture

    private struct FluxFixe: ServiceFlux {
        let resultat: Result<URL, ErreurFlux>
        func urlDeLecture(titre: String, jeton: String?) async throws -> URL { try resultat.get() }
    }

    func testLaLectureObtientLUrlOuUneErreurLisible() async throws {
        let contenu = try XCTUnwrap(echantillon().first)
        let url = URL(string: "https://cdn.test/a.m3u8")!
        let ok = LectureViewModel(contenu: contenu, flux: FluxFixe(resultat: .success(url)), jeton: { "t" }, sessionExpiree: {})
        await ok.charger()
        XCTAssertEqual(ok.etat, .pret(url))

        var expirations = 0
        let refus = LectureViewModel(contenu: contenu,
                                     flux: FluxFixe(resultat: .failure(ErreurFlux(message: "Expirée", sessionExpiree: true))),
                                     jeton: { "t" }, sessionExpiree: { expirations += 1 })
        await refus.charger()
        XCTAssertEqual(refus.etat, .erreur("Expirée"))
        XCTAssertEqual(expirations, 1, "un 401 doit renvoyer a la connexion")
    }

    func testLeFluxNEstChargeQuUneFoisMemeSiLaVueReapparait() async throws {
        final class Compteur: ServiceFlux, @unchecked Sendable {
            var appels = 0
            func urlDeLecture(titre: String, jeton: String?) async throws -> URL { appels += 1; return URL(string: "https://cdn.test/a.m3u8")! }
        }
        let flux = Compteur()
        let vm = LectureViewModel(contenu: try XCTUnwrap(echantillon().first), flux: flux, jeton: { "t" }, sessionExpiree: {})
        await vm.chargerSiBesoin()
        await vm.chargerSiBesoin() // retour du plein ecran : `.task` se relance
        XCTAssertEqual(flux.appels, 1, "recharger ferait recommencer la video")
        await vm.charger() // « Reessayer » recharge bien
        XCTAssertEqual(flux.appels, 2)
    }

    // MARK: - Messages de lecture

    func testMessagesDeLectureSelonLaCause() {
        XCTAssertTrue(MessageLecture.pour(domaine: "CoreMediaErrorDomain", code: -12642, statutHTTP: 403).contains("refusé l'accès"))
        XCTAssertTrue(MessageLecture.pour(domaine: "x", code: 0, statutHTTP: 404).contains("introuvable"))
        XCTAssertTrue(MessageLecture.pour(domaine: NSURLErrorDomain, code: NSURLErrorNotConnectedToInternet).contains("connexion"))
        XCTAssertTrue(MessageLecture.pour(domaine: NSURLErrorDomain, code: NSURLErrorAppTransportSecurityRequiresSecureConnection).contains("https"))
        XCTAssertTrue(MessageLecture.pour(domaine: "AVFoundationErrorDomain", code: -11828).contains("H.264"))
        XCTAssertTrue(MessageLecture.pour(domaine: "inconnu", code: 1).contains("Réessaie"))
    }
}
