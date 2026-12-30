import SwiftUI

/// Fiche d'une plante (`PlantDetailActivity`, Android), en feuille au-dessus du lexique : en-tete,
/// puis une carte par rubrique renseignee (une carte vide est masquee).
struct FichePlanteView: View {
    let plante: Plante
    @Environment(\.dismiss) private var fermer

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    entete
                    puces("Symptômes ciblés", plante.symptomesCibles)
                    puces("Partie utilisée", plante.partiesUtilisees)
                    puces("Propriétés", plante.proprietes)
                    puces("Formes galéniques", plante.formesGaleniques)
                    if let dose = plante.doseMaxParJour {
                        CarteSection(titre: "Dose maximale par jour") {
                            Text(dose).font(Police.texte(18, gras: true)).foregroundStyle(.black)
                        }
                    }
                    if !plante.contreIndications.isEmpty {
                        CarteSection(titre: "Contre-indications", fond: .jourMoyen) {
                            VStack(alignment: .leading, spacing: 4) {
                                ForEach(plante.contreIndications, id: \.self) {
                                    Text("• \($0)").font(Police.texte(15)).foregroundStyle(.black)
                                }
                            }
                        }
                    }
                }
                .padding(16)
            }
            .fondAppli()
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("Fermer") { fermer() } } }
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private var entete: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(plante.nom).font(Police.texte(24, gras: true, relativeTo: .title2)).foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)
            if let latin = plante.nomLatin {
                Text(latin).font(Police.texte(14)).italic().foregroundStyle(.white)
            }
            if !plante.symptomePrincipal.isEmpty {
                Text(plante.symptomePrincipal).font(Police.texte(15)).foregroundStyle(.white).padding(.top, 4)
            }
            Text("Par Audrey Retournay — Diététicienne").font(Police.texte(12)).foregroundStyle(.white.opacity(0.85))
                .padding(.top, 4)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color.orangeApp)
            .shadow(color: .black.opacity(0.15), radius: 4, y: 2))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private func puces(_ titre: String, _ valeurs: [String]) -> some View {
        if !valeurs.isEmpty {
            CarteSection(titre: titre) {
                DispositionFlux(espacement: 8) {
                    ForEach(valeurs, id: \.self) { valeur in
                        Text(valeur).font(Police.texte(14)).foregroundStyle(Color.texteRecette)
                            .padding(.horizontal, 12).frame(minHeight: 32)
                            .background(Capsule().fill(.white))
                            .overlay(Capsule().stroke(Color.gray.opacity(0.4), lineWidth: 1))
                    }
                }
            }
        }
    }
}
