import Foundation

/// Envoi d'une requete HTTP ; sa seule raison d'etre est de pouvoir etre remplace dans les tests.
protocol TransportHTTP: Sendable {
    func envoyer(_ requete: URLRequest) async throws -> (Data, Int)
}

struct TransportURLSession: TransportHTTP {
    func envoyer(_ requete: URLRequest) async throws -> (Data, Int) {
        let (data, reponse) = try await URLSession.shared.data(for: requete)
        return (data, (reponse as? HTTPURLResponse)?.statusCode ?? 0)
    }
}
