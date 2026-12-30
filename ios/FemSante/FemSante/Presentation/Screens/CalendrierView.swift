import SwiftUI

/// Onglet Calendrier : grille du mois teintee selon la douleur du jour, regles reelles et prevues.
/// Toucher un jour ouvre son detail.
struct CalendrierView: View {
    let viewModel: CalendrierViewModel
    /// Ouvre le detail d'un jour du mois affiche.
    var onOuvrirJour: (JourCalendaire) -> Void = { _ in }
    /// Ouvre « Recap pour mon medecin » (PDF).
    var onOuvrirRecap: () -> Void = {}
    /// Ouvre « Mon evolution » (courbes des mesures).
    var onOuvrirEvolution: () -> Void = {}

    private let colonnes = Array(repeating: GridItem(.flexible(), spacing: 0), count: 7)

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Espacement.l) {
                Text("Calendrier")
                    .font(Police.titre())
                    .accessibilityAddTraits(.isHeader)
                enTeteDuMois
                grille
                legende
                boutonTonal("Récap pour mon médecin", "doc.text", action: onOuvrirRecap)
                boutonTonal("Mon évolution", "ruler", action: onOuvrirEvolution)
            }
            .padding(.horizontal, Espacement.l)
            .padding(.bottom, Espacement.l)
        }
        .fondAppli()
        // Balayage horizontal : mois suivant / precedent (en plus des fleches, pour les gestes habituels).
        .gesture(DragGesture(minimumDistance: 40).onEnded { geste in
            guard abs(geste.translation.width) > abs(geste.translation.height) * 1.5 else { return }
            withAnimation(.snappy) {
                if geste.translation.width < 0 { viewModel.moisSuivant() } else { viewModel.moisPrecedent() }
            }
        })
    }

    /// Bouton « tonal » d'Android (`Widget.Material3.Button.TonalButton`) : pilule jaune doux, texte noir.
    private func boutonTonal(_ titre: String, _ icone: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(titre, systemImage: icone).font(Police.texte(16, gras: true))
                .frame(maxWidth: .infinity, minHeight: 48)
                .foregroundStyle(.black)
                .background(Color.jauneDoux, in: Capsule())
        }
        .buttonStyle(.plain)
    }

    private var enTeteDuMois: some View {
        HStack {
            fleche("chevron.left", "Mois précédent", actif: viewModel.peutAllerAuMoisPrecedent) { viewModel.moisPrecedent() }
            Spacer()
            Text(viewModel.titreDuMois)
                .font(Police.texte(20, gras: true, relativeTo: .title3))
                .accessibilityAddTraits(.isHeader)
            Spacer()
            fleche("chevron.right", "Mois suivant", actif: viewModel.peutAllerAuMoisSuivant) { viewModel.moisSuivant() }
        }
    }

    private func fleche(_ symbole: String, _ libelle: String, actif: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbole)
                .font(.title3.weight(.semibold))
                .frame(width: 48, height: 48) // cible tactile >= 48
        }
        .tint(.bleuApp)
        .disabled(!actif)
        .accessibilityLabel(libelle)
    }

    private var grille: some View {
        VStack(spacing: 0) {
            LazyVGrid(columns: colonnes, spacing: 0) {
                ForEach(GrilleCalendrier.joursDeLaSemaine, id: \.self) { nom in
                    Text(nom)
                        .font(Police.texte(12, gras: true, relativeTo: .caption))
                        .foregroundStyle(Color.texteListeAttenue)
                        .frame(maxWidth: .infinity)
                        .padding(.bottom, Espacement.xs)
                }
            }
            .accessibilityHidden(true) // chaque case annonce deja son jour
            LazyVGrid(columns: colonnes, spacing: 0) {
                ForEach(viewModel.semaines.flatMap { $0 }) { caseJour in
                    CaseJourView(donnees: caseJour)
                        .onTapGesture {
                            if caseJour.dansLeMois { onOuvrirJour(caseJour.jour) }
                            else { withAnimation(.snappy) { viewModel.afficher(caseJour.jour) } }
                        }
                        .accessibilityAddTraits(.isButton)
                }
            }
        }
        .padding(Espacement.s)
        .background(RoundedRectangle(cornerRadius: Espacement.rayonCarte).fill(Color.white)
            .shadow(color: .black.opacity(0.08), radius: 6, y: 2))
    }

    private var legende: some View {
        HStack(alignment: .top, spacing: Espacement.m) {
            CarteSection(titre: "Douleur du jour") {
                VStack(alignment: .leading, spacing: Espacement.s) {
                    ligneLegende("Faible") { RoundedRectangle(cornerRadius: 4).fill(Color.jourBon) }
                    ligneLegende("Modérée") { RoundedRectangle(cornerRadius: 4).fill(Color.jourMoyen) }
                    ligneLegende("Forte") { RoundedRectangle(cornerRadius: 4).fill(Color.jourMauvais) }
                }
            }
            CarteSection(titre: "Cycle") {
                VStack(alignment: .leading, spacing: Espacement.s) {
                    ligneLegende("Règles") { Circle().fill(Color.roseRegles) }
                    ligneLegende("Prévu") { Circle().strokeBorder(Color.roseRegles, lineWidth: 1.5) }
                }
            }
        }
        .accessibilityElement(children: .contain)
    }

    private func ligneLegende<Pastille: View>(_ texte: String, @ViewBuilder pastille: () -> Pastille) -> some View {
        HStack(spacing: Espacement.s) {
            pastille().frame(width: 16, height: 16).accessibilityHidden(true)
            Text(texte).font(Police.texte(14, relativeTo: .footnote))
        }
    }
}

/// Une case : tuile teintee, numero, goutte de regles en coin, anneau du jour.
private struct CaseJourView: View {
    let donnees: CaseCalendrier

    var body: some View {
        ZStack(alignment: .topTrailing) {
            RoundedRectangle(cornerRadius: 10)
                .fill(teinte)
                .padding(3)
                .overlay {
                    if donnees.estAujourdhui {
                        RoundedRectangle(cornerRadius: 10).strokeBorder(Color.vertAujourdhui, lineWidth: 2).padding(3)
                    }
                }
            Text("\(donnees.numero)")
                .font(Police.texte(16, gras: donnees.estAujourdhui, relativeTo: .body))
                .foregroundStyle(.black)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            if donnees.reglesReelles {
                Circle().fill(Color.roseRegles).frame(width: 6, height: 6).padding(.top, 6).padding(.trailing, 6)
            } else if donnees.reglesPrevues {
                Circle().strokeBorder(Color.roseRegles, lineWidth: 1.5).frame(width: 7, height: 7).padding(.top, 6).padding(.trailing, 6)
            }
        }
        .frame(height: 48)
        .opacity(donnees.dansLeMois ? 1 : 0.3)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(donnees.descriptionVocale)
    }

    private var teinte: Color {
        switch donnees.qualite {
        case .bonne: .jourBon
        case .moyenne: .jourMoyen
        case .difficile: .jourMauvais
        case nil: .clear
        }
    }
}
