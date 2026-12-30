import SwiftUI

/// Onglet Calendrier branche sur la base chiffree et le calcul du cycle partage avec Android.
/// Grille du mois, puis detail d'un jour (un seul niveau de navigation).
struct CalendrierEcran: View {
    @State private var viewModel: CalendrierViewModel
    @State private var jourOuvert: JourCalendaire?
    @State private var reglagesOuverts = false
    @State private var evolutionOuverte = false
    @State private var recapOuvert = false
    @State private var annonceVisible = false
    private let annonce: AnnonceBaseReinitialisee
    private let recap: RecapSource?
    private let peutGenererRecap: Bool
    private let historique: HistoriqueMesuresSource?
    private let reglages: ReglagesCycleSource
    private let detail: (JourCalendaire) -> DetailJourViewModel
    private let saisie: (JourCalendaire, JourneeJournal?) -> SaisieJourViewModel

    init(services: ServicesCycle) {
        reglages = services.reglages
        annonce = services.annonceBase
        #if DEBUG
        // `-annonceBaseDemo YES` : montre l'annonce sans toucher a l'etat reel.
        if UserDefaults.standard.bool(forKey: "annonceBaseDemo") { _annonceVisible = State(initialValue: true) }
        // `-ouvrirJour 2026-12-30` : ouvre directement le detail de ce jour.
        if let iso = UserDefaults.standard.string(forKey: "ouvrirJour"), let jour = JourCalendaire(iso: iso) { _jourOuvert = State(initialValue: jour) }
        if UserDefaults.standard.bool(forKey: "ouvrirRecap") { _recapOuvert = State(initialValue: true) } // `-ouvrirRecap YES`
        if UserDefaults.standard.bool(forKey: "ouvrirEvolution") { _evolutionOuverte = State(initialValue: true) } // `-ouvrirEvolution YES`
        if UserDefaults.standard.bool(forKey: "ouvrirReglages") { _reglagesOuverts = State(initialValue: true) } // `-ouvrirReglages YES`
        // `-calendrierDemo YES` : donnees en memoire (sans compte, sans toucher a la base).
        if UserDefaults.standard.bool(forKey: "calendrierDemo") {
            let demo = CalendrierDemo()
            _viewModel = State(initialValue: CalendrierViewModel(cycle: demo, journal: demo, reglages: services.reglages, calcul: services.calcul, invitation: services.invitation))
            detail = { DetailJourViewModel(jour: $0, cycle: demo, reglages: services.reglages, calcul: services.calcul, journal: demo, peutEnregistrer: true) }
            saisie = { SaisieJourViewModel(jour: $0, existante: $1, source: demo, peutEnregistrer: true) }
            historique = demo
            recap = demo
            peutGenererRecap = true
            return
        }
        #endif
        _viewModel = State(initialValue: CalendrierViewModel(cycle: services.cycle, journal: services.journal,
                                                             reglages: services.reglages, calcul: services.calcul, invitation: services.invitation))
        detail = { DetailJourViewModel(jour: $0, cycle: services.cycle, reglages: services.reglages, calcul: services.calcul,
                                       journal: services.entreesJournal, peutEnregistrer: services.peutEnregistrer) }
        saisie = { SaisieJourViewModel(jour: $0, existante: $1, source: services.saisieJournal, peutEnregistrer: services.peutEnregistrer) }
        historique = services.historiqueMesures
        recap = services.recap
        peutGenererRecap = services.peutEnregistrer
    }

    var body: some View {
        NavigationStack {
            CalendrierView(viewModel: viewModel, onOuvrirJour: { jourOuvert = $0 }, onOuvrirRecap: { recapOuvert = true }, onOuvrirEvolution: { evolutionOuverte = true })
                .onAppear { ouverture() } // aussi au retour du detail : la grille suit la saisie
                .navigationDestination(item: $jourOuvert) { DetailJourEcran(viewModel: detail($0), saisie: saisie) }
                .navigationDestination(isPresented: $recapOuvert) { RecapEcran(source: recap, reglages: reglages, peutGenerer: peutGenererRecap) }
                .navigationDestination(isPresented: $evolutionOuverte) { EvolutionMesuresEcran(source: historique) }
                .navigationDestination(isPresented: $reglagesOuverts) { ReglagesCycleEcran(source: reglages) }
                .alert("Comment sont tes cycles ?", isPresented: $viewModel.invitationVisible) {
                    Button("Configurer") { reglagesOuverts = true }
                    Button("Plus tard", role: .cancel) {}
                } message: {
                    Text("Pour un suivi adapté à ta situation, renseigne tes cycles dans tes préférences. Tu pourras les modifier à tout moment.")
                }
                .toolbar(.hidden, for: .navigationBar)
                .sheet(isPresented: $annonceVisible) {
                    BaseReinitialiseeView {
                        annonce.marquerVue()
                        annonceVisible = false
                    }
                }
                .onChange(of: annonceVisible) { _, visible in
                    if !visible { viewModel.proposerInvitationSiBesoin() } // l'invitation attend la fin de l'annonce
                }
        }
        .tint(Color.bleuApp)
    }

    /// A chaque affichage de l'onglet : la grille suit la saisie ; l'annonce d'une base remplacee passe avant l'invitation.
    private func ouverture() {
        viewModel.rafraichir()
        if annonce.enAttente { annonceVisible = true } else if !annonceVisible { viewModel.proposerInvitationSiBesoin() }
    }
}
