import SwiftUI

/// Lecture d'un contenu : obtient l'URL de flux, affiche le lecteur video ou audio, gere les
/// erreurs (message clair + « Reessayer »), le PDF et la mise en pause (arriere-plan, enregistrement).
struct LecteurMediaEcran: View {
    let contenu: ContenuMedia
    let urlPdf: URL?

    @State private var viewModel: LectureViewModel
    @State private var lecteur = LecteurMedia()
    @State private var enregistrement = EtatEnregistrementEcran()
    @State private var pdfOuvert = false
    @Environment(\.scenePhase) private var phase

    init(contenu: ContenuMedia, urlPdf: URL?, session: SessionStore, flux: ServiceFlux = FluxRepository.parDefaut()) {
        self.contenu = contenu
        self.urlPdf = urlPdf
        _viewModel = State(initialValue: LectureViewModel(
            contenu: contenu, flux: flux, jeton: { session.jeton }, sessionExpiree: { session.deconnecter() }))
    }

    var body: some View {
        Group {
            if enregistrement.estEnregistre {
                message("Le contenu est masqué pendant l'enregistrement de l'écran.")
            } else {
                switch viewModel.etat {
                case .chargement:
                    ProgressView("Chargement…").frame(maxWidth: .infinity, maxHeight: .infinity)
                case .pret:
                    if contenu.type == .video {
                        LecteurVideoView(titre: contenu.titre, lecteur: lecteur, aPdf: contenu.aPdf) { pdfOuvert = true }
                    } else {
                        LecteurAudioView(titre: contenu.titre, lecteur: lecteur)
                    }
                case .erreur(let texte):
                    VStack(spacing: Espacement.l) {
                        message(texte)
                        Bouton(titre: "Réessayer", style: .action) { Task { await viewModel.charger() } }
                    }
                }
            }
        }
        .fondAppli()
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.chargerSiBesoin() }
        .onChange(of: viewModel.etat) { _, etat in
            if case .pret(let url) = etat { lecteur.lire(url, titre: contenu.titre, ecranVerrouille: contenu.type == .audio) }
        }
        .onChange(of: lecteur.erreur) { _, erreur in
            if let erreur { viewModel.signalerErreurLecture(erreur) }
        }
        .onChange(of: enregistrement.estEnregistre) { _, actif in if actif { lecteur.pause() } }
        // Comme Android (`onPause`) : une video se met en pause quand on quitte l'appli. L'audio, lui,
        // continue en arriere-plan (demande UX : ecouter les meditations ecran verrouille).
        .onChange(of: phase) { _, nouvelle in if nouvelle == .background && contenu.type == .video { lecteur.pause() } }
        // Le plein ecran du lecteur systeme fait aussi disparaitre cette vue : on ne coupe pas le flux dans ce cas.
        .onDisappear { if !lecteur.pleinEcran { lecteur.arreter() } }
        .sheet(isPresented: $pdfOuvert) {
            NavigationStack {
                LecteurPdfView(titre: contenu.titre, url: urlPdf)
                    .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Fermer") { pdfOuvert = false } } }
            }
        }
    }

    private func message(_ texte: String) -> some View {
        Text(texte).font(Police.texte(16)).foregroundStyle(.secondary)
            .multilineTextAlignment(.center).padding(32).frame(maxWidth: .infinity)
    }
}
