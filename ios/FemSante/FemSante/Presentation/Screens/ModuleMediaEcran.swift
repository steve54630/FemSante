import SwiftUI

/// Module « Bien dans ta tete » ou « Bien dans ton corps », plein ecran depuis Decouvrir.
/// Navigation : Decouvrir > module > lecteur (le PDF s'ouvre en feuille au-dessus de la video).
struct ModuleMediaEcran: View {
    let module: ModuleMedia
    @Environment(\.dismiss) private var fermer
    @Environment(AccesContenuStore.self) private var acces
    @Environment(SessionStore.self) private var session

    var body: some View {
        Contenu(module: module, acces: acces, session: session) { fermer() }
    }

    /// Separe pour creer le ViewModel une seule fois, avec l'acces et la session en main.
    private struct Contenu: View {
        let session: SessionStore
        let fermer: () -> Void
        @State private var viewModel: ModuleMediaViewModel
        @State private var ouvert: ContenuMedia?
        @State private var premiumAffiche = false

        init(module: ModuleMedia, acces: AccesContenuStore, session: SessionStore, fermer: @escaping () -> Void) {
            self.session = session
            self.fermer = fermer
            _viewModel = State(initialValue: ModuleMediaViewModel(module: module, source: MediaRepository.partage, acces: acces))
        }

        var body: some View {
            NavigationStack {
                ModuleMediaView(viewModel: viewModel) { contenu in
                    if viewModel.estVerrouille(contenu) { premiumAffiche = true } else { ouvert = contenu }
                }
                .navigationBarTitleDisplayMode(.inline)
                .toolbar { ToolbarItem(placement: .topBarLeading) { retour } }
                #if DEBUG
                .toolbar { ToolbarItem(placement: .topBarTrailing) { Menu("Démo") { ToggleAccesDemo() } } }
                #endif
                .navigationDestination(item: $ouvert) { contenu in
                    LecteurMediaEcran(contenu: contenu, urlPdf: MediaRepository.partage.urlPdf(de: contenu), session: session)
                }
                .sheet(isPresented: $premiumAffiche) { PremiumEcran() }
            }
            #if DEBUG
            .onAppear {
                // `-lireMedia "Titre"` ouvre directement un contenu (avec `-fluxDemo YES` sans compte).
                if let titre = UserDefaults.standard.string(forKey: "lireMedia") {
                    ouvert = MediaRepository.partage.contenus(de: viewModel.module).first { $0.titre == titre }
                }
            }
            #endif
        }

        private var retour: some View {
            Button { fermer() } label: { Label("Découvrir", systemImage: "chevron.left") }
                .accessibilityLabel("Retour à Découvrir")
        }
    }
}
