import SwiftUI
import PDFKit

/// « Recap pour mon medecin » (`dialog_report_options`, Android) : periode, niveau de detail, note de confidentialite.
struct RecapView: View {
    @Bindable var viewModel: RecapViewModel
    var onCreer: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Espacement.m) {
                Text("Récap pour mon médecin").font(Police.titre(32)).minimumScaleFactor(0.7).accessibilityAddTraits(.isHeader)
                CarteSection(titre: "Sur quelle période ?") {
                    DispositionFlux(espacement: 8) {
                        ForEach(PeriodeRecap.allCases, id: \.self) { p in
                            PuceFiltre(titre: p.libelle, active: viewModel.periode == p) { viewModel.periode = p }
                        }
                    }
                }
                CarteSection(titre: "Niveau de détail") {
                    DispositionFlux(espacement: 8) {
                        ForEach(DetailRecap.allCases, id: \.self) { d in
                            PuceFiltre(titre: d.libelle, active: viewModel.detail == d) { viewModel.detail = d }
                        }
                    }
                }
                Text(RecapViewModel.notePrivee).font(Police.texte(13)).foregroundStyle(.secondary)
                if let erreur = viewModel.erreur {
                    Text(erreur).font(Police.texte(14, gras: true)).foregroundStyle(.red).accessibilityLabel("Erreur : \(erreur)")
                }
                Bouton(titre: "Créer le récap", icone: "doc.text", pleineLargeur: true, action: onCreer)
            }
            .padding(.horizontal, Espacement.l)
            .padding(.bottom, Espacement.l)
        }
        .fondAppli()
        .toolbar(.hidden, for: .tabBar)
    }
}

/// Apercu du PDF cree, avec la feuille de partage du systeme (Messages, Mail, « Enregistrer dans Fichiers »…).
struct ApercuRecapView: View {
    let fichier: URL

    var body: some View {
        Group {
            if let document = PDFDocument(url: fichier) {
                VuePdf(document: document).ignoresSafeArea(edges: .bottom)
            } else {
                Text("Impossible d'afficher le récap.").font(Police.texte(16)).foregroundStyle(.secondary).padding(32)
            }
        }
        .navigationTitle("Récap de suivi")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                ShareLink(item: fichier) { Label("Partager", systemImage: "square.and.arrow.up") }
            }
        }
    }
}
