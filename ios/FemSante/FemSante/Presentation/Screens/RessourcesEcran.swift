import SwiftUI

/// Ecran Ressources branche sur les vraies donnees, avec ouverture d'une fiche PDF.
struct RessourcesEcran: View {
    @State private var viewModel = RessourcesViewModel(source: RessourcesRepository.partage)
    @State private var documentOuvert: DocumentRessource?
    @State private var fodmapOuvert = false
    @State private var premiumOuvert = false
    @State private var micronutrimentsOuvert = false
    @Environment(AccesContenuStore.self) private var acces

    var body: some View {
        RessourcesView(viewModel: viewModel) { ligne in
            switch ligne {
            case .document(let document): documentOuvert = document
            case .fodmap: fodmapOuvert = true
            case .micronutriments: micronutrimentsOuvert = true
            }
        }
        #if DEBUG
        // Pour verifier le lecteur sans cliquer : `-ouvrirPdf gluten`.
        .onAppear {
            // `-ouvrirModule fodmap|micronutriments` ouvre directement un module.
            switch UserDefaults.standard.string(forKey: "ouvrirModule") {
            case "premium": premiumOuvert = true
            case "fodmap": fodmapOuvert = true
            case "micronutriments": micronutrimentsOuvert = true
            default: break
            }
            if let id = UserDefaults.standard.string(forKey: "ouvrirPdf") {
                documentOuvert = RessourcesRepository.partage.documents().first { $0.id == id }
            }
        }
        #endif
        .sheet(isPresented: $premiumOuvert) { PremiumEcran() }
        .navigationDestination(isPresented: $fodmapOuvert) { FodmapEcran() }
        .navigationDestination(isPresented: $micronutrimentsOuvert) { MicronutrimentsEcran(acces: acces) }
        .navigationDestination(item: $documentOuvert) { document in
            LecteurPdfView(titre: document.titre, url: RessourcesRepository.partage.urlPdf(de: document))
        }
    }
}
