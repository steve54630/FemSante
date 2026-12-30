import SwiftUI

/// « Ta recette du jour » (`cardRecipeOfDay`, Android) : titre, duree et categorie, et la phase si la recette vient d'elle.
struct RecetteDuJourCarte: View {
    let recette: RecetteDuJour
    /// « lutéale », ou `nil` si la phase n'est pas exploitable.
    let phase: String?
    let ouvrir: () -> Void

    var body: some View {
        Carte {
            VStack(alignment: .leading, spacing: Espacement.s) {
                Text("🍽️ Ta recette du jour")
                    .font(Police.texte(12, gras: true))
                    .foregroundStyle(Color.orangeApp)
                Text(recette.recette.titre).font(Police.texte(18, gras: true))
                Text(recette.recette.ligneMeta).font(Police.texte(14)).foregroundStyle(.secondary)
                // Seulement si la recette vient de la phase : jamais une phase potentiellement fausse (repli).
                if recette.personnalisee, let phase {
                    Text("Adaptée à ta phase \(phase)").font(Police.texte(13)).foregroundStyle(Color.bleuApp)
                }
                Bouton(titre: "Voir la recette", style: .action, action: ouvrir)
                    .padding(.top, Espacement.xs)
                    .accessibilityLabel("Voir la recette \(recette.recette.titre)")
            }
        }
    }
}

/// « Pour ta phase » (`cardPhaseMicronutrients`, Android) : les micronutriments de la phase, en pastilles.
struct MicronutrimentsPhaseCarte: View {
    let micronutriments: [Micronutriment]
    let phase: String
    let ouvrir: (Micronutriment) -> Void

    var body: some View {
        Carte {
            VStack(alignment: .leading, spacing: Espacement.s) {
                Text("🌿 Pour ta phase \(phase)")
                    .font(Police.texte(14, gras: true))
                    .accessibilityAddTraits(.isHeader)
                DispositionFlux(espacement: 8) {
                    ForEach(micronutriments) { fiche in
                        PuceFiltre(titre: fiche.nom, active: false) { ouvrir(fiche) }
                    }
                }
            }
        }
    }
}
