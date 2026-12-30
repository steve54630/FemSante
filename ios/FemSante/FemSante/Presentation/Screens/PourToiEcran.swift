import SwiftUI

/// Onglet « Pour toi » branche sur la saisie reelle du jour (base chiffree) et sur les contenus de l'appli.
/// - Le bandeau ouvre la saisie du jour (`EntryAddActivity`, Android).
/// - Une recommandation ouvre son contenu (`RecommendationLauncher`, Android) ; un contenu premium sans acces mene a l'ecran Premium.
/// En DEBUG, `-pourToiDemo YES` remet le selecteur de scenarios pour verifier les cas sans compte.
struct PourToiEcran: View {
    @Environment(SessionStore.self) private var session
    @Environment(AccesContenuStore.self) private var acces

    @State private var viewModel: PourToiViewModel
    @State private var saisieOuverte = false
    @State private var destination: DestinationRecommandation?
    @State private var premiumAffiche = false
    @State private var nutritionOuverte = false
    @State private var recetteOuverte: Recette?
    @State private var micronutrimentOuvert: Micronutriment?
    private let services: ServicesCycle
    #if DEBUG
    private let saisieDemo: SaisieDemo?
    @State private var scenario: ScenarioDemo = .journeeDifficile
    #endif

    init(services: ServicesCycle) {
        self.services = services
        let catalogue = CatalogueTagsRepository()
        #if DEBUG
        if UserDefaults.standard.bool(forKey: "pourToiDemo") {
            let demo = SaisieDemo()
            saisieDemo = demo
            _viewModel = State(initialValue: Self.viewModel(services: services, saisie: demo, catalogue: catalogue))
            return
        }
        saisieDemo = nil
        #endif
        _viewModel = State(initialValue: Self.viewModel(services: services, saisie: SaisieDuJourRepository(journal: services.entreesJournal), catalogue: catalogue))
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                #if DEBUG
                if let saisieDemo {
                    Picker("Scénario de démonstration", selection: $scenario) {
                        ForEach(ScenarioDemo.allCases) { Text($0.rawValue).tag($0) }
                    }
                    .pickerStyle(.menu)
                    .padding(.horizontal)
                    .onChange(of: scenario) { _, nouveau in
                        saisieDemo.scenario = nouveau
                        Task { await viewModel.rafraichir() }
                    }
                }
                #endif
                PourToiView(viewModel: viewModel, onRemplirJournal: { saisieOuverte = true }, onOuvrir: ouvrir,
                            onOuvrirRecette: ouvrirRecette, onOuvrirMicronutriment: ouvrirMicronutriment)
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(isPresented: $saisieOuverte) {
                SaisieJourEcran(viewModel: SaisieJourViewModel(jour: .aujourdhui(), existante: nil, source: services.saisieJournal,
                                                               peutEnregistrer: services.peutEnregistrer))
            }
            .navigationDestination(item: $destination) { cible in
                switch cible {
                case .pdf(let nom):
                    LecteurPdfView(titre: Self.titre(de: nom), url: Bundle.main.url(forResource: (nom as NSString).deletingPathExtension, withExtension: "pdf"))
                case .media(let contenu):
                    LecteurMediaEcran(contenu: contenu, urlPdf: MediaRepository.partage.urlPdf(de: contenu), session: session)
                case .fiche(let fiche):
                    FicheNaturoView(fiche: fiche)
                case .nutrition:
                    EmptyView() // gere par la couverture plein ecran ci-dessous
                }
            }
            .navigationDestination(item: $recetteOuverte) { RecetteDetailView(recette: $0) }
            .sheet(item: $micronutrimentOuvert) { FicheMicronutrimentView(fiche: $0) }
            .sheet(isPresented: $premiumAffiche) { PremiumEcran() }
            .fullScreenCover(isPresented: $nutritionOuverte) { NutritionView(onglet: .recettes) }
        }
        .tint(Color.bleuApp)
        #if DEBUG
        .onAppear {
            // `-ouvrirSaisieDuJour YES` : le bandeau ouvre la saisie ; `-ouvrirReco 0` : ouvre la n-ieme recommandation (apres chargement).
            if UserDefaults.standard.bool(forKey: "ouvrirSaisieDuJour") { saisieOuverte = true }
        }
        #endif
    }

    /// La phase vient du cycle reel (calcul partage) ; `nil` sans base ou pour le profil « absent ou pilule ».
    private static func viewModel(services: ServicesCycle, saisie: SaisieDuJourSource, catalogue: CatalogueSource) -> PourToiViewModel {
        PourToiViewModel(
            saisie: saisie, catalogue: catalogue,
            recettes: RecettesRepository.partage, micronutriments: MicronutrimentsRepository.partage,
            phase: { services.cycle.flatMap { PhaseCycleActuelle(cycle: $0, reglages: services.reglages, calcul: services.calcul).phase() } })
    }

    /// Une recette premium sans acces mene a l'ecran Premium (comme `PremiumUpsellActivity`, Android).
    private func ouvrirRecette(_ recette: Recette) {
        if recette.estPremium && !acces.aAcces { premiumAffiche = true } else { recetteOuverte = recette }
    }

    private func ouvrirMicronutriment(_ fiche: Micronutriment) {
        if fiche.estPremium && !acces.aAcces { premiumAffiche = true } else { micronutrimentOuvert = fiche }
    }

    private func ouvrir(_ reco: Recommandation) {
        guard let cible = DestinationRecommandation.pour(reco, medias: MediaRepository.partage.tousLesContenus(),
                                                         fiches: FichesNaturoRepository.partage.fiches()) else { return }
        switch cible {
        case .nutrition:
            nutritionOuverte = true
        case .media(let contenu) where contenu.estPremium && !acces.aAcces:
            premiumAffiche = true
        default:
            destination = cible
        }
    }

    /// « gluten.pdf » -> « Gluten » (meme regle que le titre d'une recommandation).
    private static func titre(de nomFichier: String) -> String {
        Recommandation(type: .pdf, id: nomFichier, score: 0).titre
    }
}
