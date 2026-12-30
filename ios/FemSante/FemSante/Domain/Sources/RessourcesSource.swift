import Foundation

protocol RessourcesSource {
    /// Toutes les fiches, dans l'ordre du JSON.
    func documents() -> [DocumentRessource]
    /// Emplacement du fichier PDF dans l'appli, `nil` s'il est absent.
    func urlPdf(de document: DocumentRessource) -> URL?
}
