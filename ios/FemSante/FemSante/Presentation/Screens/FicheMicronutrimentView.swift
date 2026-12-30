import SwiftUI

/// Fiche detaillee d'un micronutriment (`MicronutrientDetailActivity`, Android), presentee en feuille
/// au-dessus de la liste : en-tete (groupe, nom, autre nom, phases cles), apports par profil, sources
/// (pour 100 g), cofacteurs et notes si presents.
struct FicheMicronutrimentView: View {
    let fiche: Micronutriment
    @Environment(\.dismiss) private var fermer

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    entete
                    CarteSection(titre: "Apports conseillés") {
                        VStack(spacing: 0) {
                            ligne("Femmes", "\(fiche.apports.femmes) \(fiche.unite)")
                            ligne("Hommes", "\(fiche.apports.hommes) \(fiche.unite)")
                            ligne("Enceintes", "\(fiche.apports.enceintes) \(fiche.unite)")
                            ligne("Allaitantes", "\(fiche.apports.allaitantes) \(fiche.unite)")
                        }
                    }
                    CarteSection(titre: "Sources (pour 100 g)") {
                        VStack(spacing: 0) {
                            ForEach(fiche.sources, id: \.self) { ligne($0.nom, $0.teneur, valeurGrasse: true) }
                        }
                    }
                    if let cofacteurs = fiche.cofacteurs, !cofacteurs.isEmpty {
                        CarteSection(titre: "Cofacteurs d'assimilation") { texte(cofacteurs) }
                    }
                    if let notes = fiche.notes, !notes.isEmpty {
                        CarteSection(titre: "À savoir", fond: .jourMoyen) { texte(notes) }
                    }
                }
                .padding(16)
            }
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) { Button("Fermer") { fermer() } }
            }
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var entete: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(fiche.groupe.libelle).font(Police.texte(13, gras: true)).foregroundStyle(.white)
            Text(fiche.nom).font(Police.texte(24, gras: true, relativeTo: .title2)).foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)
            if let autre = fiche.autreNom, !autre.trimmingCharacters(in: .whitespaces).isEmpty {
                Text(autre).font(Police.texte(15)).foregroundStyle(.white)
            }
            if !fiche.phases.isEmpty {
                DispositionFlux(espacement: 8) {
                    ForEach(fiche.phases, id: \.self) { phase in
                        Text(phase).font(Police.texte(14)).foregroundStyle(Color.texteRecette)
                            .padding(.horizontal, 12).frame(minHeight: 32)
                            .background(Capsule().fill(.white))
                    }
                }
                .padding(.top, 8)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color.bleuApp)
            .shadow(color: .black.opacity(0.15), radius: 4, y: 2))
    }

    /// Ligne a deux colonnes : libelle a gauche, valeur a droite (`twoColumnRow`, Android).
    private func ligne(_ libelle: String, _ valeur: String, valeurGrasse: Bool = false) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(libelle).font(Police.texte(15)).foregroundStyle(Color.texteRecette)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(valeur).font(Police.texte(15, gras: valeurGrasse)).foregroundStyle(Color.texteRecette)
                .multilineTextAlignment(.trailing).padding(.leading, 12)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private func texte(_ contenu: String) -> some View {
        Text(contenu).font(Police.texte(16)).foregroundStyle(.black)
    }
}
