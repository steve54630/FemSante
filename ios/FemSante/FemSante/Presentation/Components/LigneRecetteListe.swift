import SwiftUI

/// Ligne recette de la liste : titre + compteur `− N +` (la recette est retiree quand on descend a 0).
/// Boutons de 48 pt de zone tactile, avec libelle pour VoiceOver (`recipeRow` / `stepButton`, Android).
struct LigneRecetteListe: View {
    let choisie: RecetteChoisie
    let onMoins: () -> Void
    let onPlus: () -> Void

    var body: some View {
        HStack(spacing: 0) {
            Text(choisie.recette.titre)
                .font(Police.texte(15))
                .foregroundStyle(Color.texteListe)
                .frame(maxWidth: .infinity, alignment: .leading)
            bouton("–", description: "Retirer une part", action: onMoins)
            Text("\(choisie.nombre)")
                .font(Police.texte(15))
                .foregroundStyle(Color.texteListe)
                .frame(minWidth: 28)
            bouton("+", description: "Ajouter une part", action: onPlus)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .contain)
    }

    private func bouton(_ libelle: String, description: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(libelle)
                .font(Police.texte(20))
                .foregroundStyle(Color.orangeApp)
                .frame(minWidth: 48, minHeight: 48)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(description)
    }
}
