import SwiftUI

/// Fiche native d'une fiche de naturopathie (`ToolboxFileDetailActivity`, Android) : en-tete orange
/// (categorie, titre, auteur), resume, elements, modes d'application, precautions (carte masquee si vide).
struct FicheNaturoView: View {
    let fiche: FicheNaturo

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                entete
                if !fiche.resume.isEmpty {
                    carte { Text(fiche.resume).font(Police.texte(16)).foregroundStyle(.black) }
                }
                if !fiche.elements.isEmpty {
                    CarteSection(titre: "Ingrédients / Éléments") {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(fiche.elements, id: \.self) { element in
                                elementView(element)
                            }
                        }
                    }
                }
                if !fiche.protocoles.isEmpty {
                    CarteSection(titre: "Mode d'application") {
                        VStack(alignment: .leading, spacing: 0) {
                            ForEach(fiche.protocoles, id: \.self) { protocoleView($0) }
                        }
                    }
                }
                if !fiche.precautions.isEmpty {
                    CarteSection(titre: "Précautions et sécurité", fond: .jourMoyen) {
                        VStack(alignment: .leading, spacing: 4) {
                            ForEach(fiche.precautions, id: \.self) { Text("• \($0)").font(Police.texte(15)).foregroundStyle(.black) }
                        }
                    }
                }
            }
            .padding(16)
        }
        .fondAppli()
        .navigationBarTitleDisplayMode(.inline)
    }

    private var entete: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(fiche.categorie.libelle.uppercased()).font(Police.texte(13, gras: true)).foregroundStyle(.white.opacity(0.9))
            Text(fiche.titre).font(Police.texte(24, gras: true, relativeTo: .title2)).foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)
            Text("Par \(fiche.auteur.nom) — \(fiche.auteur.role)").font(Police.texte(12)).foregroundStyle(.white.opacity(0.85))
                .padding(.top, 4)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18).fill(Color.orangeApp)
            .shadow(color: .black.opacity(0.15), radius: 4, y: 2))
        .accessibilityElement(children: .combine)
    }

    private func carte<Contenu: View>(@ViewBuilder _ contenu: () -> Contenu) -> some View {
        contenu()
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: Espacement.rayonCarte).fill(Color.white)
                .shadow(color: .black.opacity(0.1), radius: 3, y: 1))
    }

    private func elementView(_ element: ElementNaturo) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(element.titre).font(Police.texte(15, gras: true)).foregroundStyle(.black)
            let details = [
                element.proprietes.isEmpty ? nil : "Propriétés : \(element.proprietes.joined(separator: ", "))",
                element.contreIndications.isEmpty ? nil : "Contre-indications : \(element.contreIndications.joined(separator: ", "))",
            ].compactMap { $0 }
            if !details.isEmpty {
                Text(details.joined(separator: "\n")).font(Police.texte(13)).foregroundStyle(.black.opacity(0.8))
            }
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func protocoleView(_ protocole: ProtocoleNaturo) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(protocole.indication).font(Police.texte(14, gras: true)).foregroundStyle(Color.orangeApp)
            if !protocole.zone.isEmpty {
                Text("Zone : \(protocole.zone)").font(Police.texte(13)).italic().foregroundStyle(.black)
            }
            if !protocole.etapes.isEmpty {
                Text(protocole.etapes.enumerated().map { "\($0.offset + 1). \($0.element)" }.joined(separator: "\n"))
                    .font(Police.texte(13)).foregroundStyle(.black).padding(.top, 4)
            }
        }
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}
