import SwiftUI

/// Ecran d'annonce du premium (`activity_premium_upsell.xml`) : avantages, tarifs, arguments de
/// confiance, puis « Continuer » ou « Plus tard ». Presente en feuille depuis un contenu verrouille.
struct PremiumView: View {
    @Bindable var viewModel: PremiumViewModel
    var plusTard: () -> Void = {}

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                Circle().fill(Color.orangeApp).frame(width: 96, height: 96)
                    .overlay(Image(systemName: "star.fill").font(.system(size: 44)).foregroundStyle(Color.jauneApp))
                    .padding(.top, Espacement.l)
                    .accessibilityHidden(true)

                Text("Passe à la vitesse supérieure")
                    .font(Police.titre(32)).multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity).padding(.top, Espacement.l)
                    .accessibilityAddTraits(.isHeader)

                Text("Débloque l'intégralité des protocoles pour soulager durablement tes douleurs, calmer l'inflammation et retrouver un équilibre hormonal.")
                    .font(Police.texte(15)).foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.top, Espacement.s)

                avantage("🧘‍♀️ Mouvement & Renforcement",
                         "Accès complet à toutes les vidéos de Pilates, Fitness et aux séances de Yoga « Calme intérieur ».")
                avantage("🧠 Thérapies psycho-corporelles avancées",
                         "Tous les modules de sophrologie dynamique (épaules, miroir, éventails) et sophrologie profonde (déplacement du négatif), les séances d'auto-hypnose pour l'apaisement et d'art-thérapie ciblée (tristesse, peur, gestion des émotions).")
                avantage("🌿 Méditations guidées spécifiques",
                         "Séances audio exclusives pour calmer la douleur, apaiser la colère et restaurer la confiance en soi.")

                Text("Tarifs").font(Police.texte(18, gras: true))
                    .frame(maxWidth: .infinity, alignment: .leading).padding(.top, Espacement.l)
                    .accessibilityAddTraits(.isHeader)

                ForEach(viewModel.offres) { offre in
                    CarteOffre(offre: offre, estChoisie: viewModel.estChoisie(offre)) { viewModel.choisir(offre) }
                }

                VStack(alignment: .leading, spacing: Espacement.xs) {
                    confiance("🔒 Paiement 100 % sécurisé et sans engagement pour l'abonnement d'un mois")
                    confiance("🌿 Zéro revente de données intimes : tes informations de santé restent strictement confidentielles et protégées.")
                    confiance("💜 Un pourcentage des bénéfices est reversé à Asso'SOPK et Justice Endométriose.")
                }
                .padding(.top, Espacement.l)

                Bouton(titre: viewModel.libelleBouton, style: .principal, pleineLargeur: true) { viewModel.valider() }
                    .padding(.top, Espacement.l)

                Button("Plus tard", action: plusTard)
                    .font(Police.texte(16, gras: true)).foregroundStyle(Color.bleuApp)
                    .frame(minHeight: 48).padding(.top, Espacement.s)
            }
            .padding(Espacement.l)
        }
        .fondAppli()
    }

    private func avantage(_ titre: String, _ description: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(titre).font(Police.texte(15, gras: true))
            Text(description).font(Police.texte(14)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, Espacement.l)
    }

    private func confiance(_ texte: String) -> some View {
        Text(texte).font(Police.texte(13)).foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}
