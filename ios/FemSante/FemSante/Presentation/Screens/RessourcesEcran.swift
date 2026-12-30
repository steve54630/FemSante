import os
import SwiftUI

/// Ecran Ressources branche sur les vraies donnees, avec ouverture d'une fiche PDF.
struct RessourcesEcran: View {
    @State private var viewModel = RessourcesViewModel(source: RessourcesRepository.partage)
    @State private var documentOuvert: DocumentRessource?

    var body: some View {
        RessourcesView(viewModel: viewModel) { ligne in
            switch ligne {
            case .document(let document): documentOuvert = document
            case .micronutriments, .fodmap:
                // Modules natifs pas encore construits : seule la destination est connue.
                Logger(subsystem: "fr.femsante.app", category: "navigation")
                    .info("Navigation : vers \(ligne.titre, privacy: .public) (module pas encore construit)")
            }
        }
        #if DEBUG
        // Pour verifier le lecteur sans cliquer : `-ouvrirPdf gluten`.
        .onAppear {
            if let id = UserDefaults.standard.string(forKey: "ouvrirPdf") {
                documentOuvert = RessourcesRepository.partage.documents().first { $0.id == id }
            }
        }
        #endif
        .navigationDestination(item: $documentOuvert) { document in
            LecteurPdfView(titre: document.titre, url: RessourcesRepository.partage.urlPdf(de: document))
        }
    }
}
