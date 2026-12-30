import SwiftUI
import os

/// Ecran premium branche : « Plus tard » ferme la feuille ; « Continuer » attend le paiement iOS
/// (achat integre Apple, a decider) et ne fait que journaliser pour l'instant.
struct PremiumEcran: View {
    @Environment(\.dismiss) private var fermer
    @State private var viewModel = PremiumViewModel { offre in
        Logger(subsystem: "fr.femsante.app", category: "premium")
            .info("Abonnement : offre \(offre.cle, privacy: .public) choisie (paiement pas encore construit)")
    }

    var body: some View {
        PremiumView(viewModel: viewModel) { fermer() }
    }
}
