import SwiftUI

/// Fiche recette native (`activity_recette_detail.xml` + `RecetteDetailActivity`) :
/// en-tete orange (categorie, titre, puces de temps/portions), bouton liste, ingredients par section,
/// preparation, conseil nutritionnel (seulement s'il existe).
struct RecetteDetailView: View {
    let recette: Recette
    @Environment(ListeCoursesStore.self) private var liste

    private var dansLaListe: Bool { liste.contient(recette.id) }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                entete
                Bouton(titre: dansLaListe ? "Retirer de ma liste" : "Ajouter à ma liste",
                       icone: dansLaListe ? "xmark" : "plus", pleineLargeur: true) {
                    if dansLaListe { liste.retirer(recette.id) } else { liste.ajouter(recette.id) }
                }
                carte(titre: "Ingrédients") { ingredients }
                carte(titre: "Préparation") { etapes }
                if let conseil = recette.conseilNutrition, !conseil.isEmpty {
                    carte(titre: "Le conseil nutritionnel", fond: .jourMoyen) {
                        Text(conseil).font(Police.texte(16)).foregroundStyle(.black)
                    }
                }
            }
            .padding(16)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar) // comme l'activite de detail d'Android : pas de barre du bas
    }

    private var entete: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(recette.categorie.libelle.uppercased())
                .font(Police.texte(13, gras: true)).foregroundStyle(.white.opacity(0.9))
            Text(recette.titre)
                .font(Police.texte(24, gras: true, relativeTo: .title2)).foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
            DispositionFlux(espacement: 8) {
                ForEach(puces, id: \.self) { texte in
                    Text(texte)
                        .font(Police.texte(14)).foregroundStyle(Color.texteRecette)
                        .padding(.horizontal, 12).frame(minHeight: 32)
                        .background(Capsule().fill(.white))
                }
            }
            .padding(.top, 8)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color.orangeApp)
            .shadow(color: .black.opacity(0.15), radius: 4, y: 2))
    }

    private var puces: [String] {
        var liste: [String] = []
        if let prep = recette.minutesPreparation { liste.append("Prépa \(prep) min") }
        if let cuisson = recette.minutesCuisson { liste.append(cuisson <= 0 ? "Sans cuisson" : "Cuisson \(cuisson) min") }
        if let portions = recette.portions, !portions.trimmingCharacters(in: .whitespaces).isEmpty { liste.append(portions) }
        return liste
    }

    private var ingredients: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(recette.ingredients.enumerated()), id: \.offset) { index, ingredient in
                if let section = ingredient.section, section != recette.ingredients[safe: index - 1]?.section {
                    Text(section)
                        .font(Police.texte(13, gras: true)).foregroundStyle(Color.orangeApp)
                        .padding(.top, 10).padding(.bottom, 2)
                        .accessibilityAddTraits(.isHeader)
                }
                ligne(ingredient)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func ligne(_ ingredient: IngredientRecette) -> some View {
        let quantite = [ingredient.quantite, ingredient.unite]
            .compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " ")
        var texte = Text("•  ")
        if !quantite.isEmpty { texte = texte + Text(quantite).bold() + Text(" ") }
        texte = texte + Text(ingredient.nom)
        if let note = ingredient.note, !note.isEmpty {
            texte = texte + Text("  \(note)").italic().font(Police.texte(13.5)).foregroundColor(.noteRecette)
        }
        return texte
            .font(Police.texte(15)).foregroundColor(.texteRecette)
            .lineSpacing(2).padding(.vertical, 3)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var etapes: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(recette.etapes.enumerated()), id: \.offset) { index, etape in
                (Text("\(index + 1).  ").bold().foregroundColor(.orangeApp) + Text(etape))
                    .font(Police.texte(15)).foregroundColor(.texteRecette)
                    .lineSpacing(3).padding(.vertical, 5)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    /// Carte de section : titre bleu en capitales, filet, contenu (`SummarySectionTitle` / `SummaryDivider`).
    private func carte<Contenu: View>(titre: String, fond: Color = .white,
                                      @ViewBuilder contenu: () -> Contenu) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(titre.uppercased())
                .font(Police.texte(14, gras: true)).foregroundStyle(Color.bleuApp)
                .accessibilityAddTraits(.isHeader)
            Rectangle().fill(Color(hex: 0xE0E0E0)).frame(height: 1).padding(.top, 6).padding(.bottom, 10)
            contenu()
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: Espacement.rayonCarte).fill(fond)
            .shadow(color: .black.opacity(0.1), radius: 3, y: 1))
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? { indices.contains(index) ? self[index] : nil }
}
