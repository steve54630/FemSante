import SwiftUI

/// Carte d'un aliment (`item_fodmap_card.xml`) : pastille couleur **et mot du statut**, nom, categorie.
/// Un tap deplie la portion-limite et les remarques dans la carte (pas d'ecran de detail).
struct CarteAlimentFodmap: View {
    let aliment: AlimentFodmap
    let estDeplie: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: Espacement.m) {
                    RoundedRectangle(cornerRadius: 2).fill(aliment.statut.couleur).frame(width: 12, height: 12)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(aliment.nom).font(Police.texte(16, gras: true)).foregroundStyle(Color.primary)
                        Text("\(aliment.categorie.libelle) · \(aliment.statut.libelle)")
                            .font(Police.texte(13)).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(minHeight: 48)

                if estDeplie {
                    Rectangle().fill(Color(hex: 0xE0E0E0)).frame(height: 1).padding(.top, Espacement.s).padding(.bottom, 10)
                    Text("Portion limite : \(aliment.portion)")
                        .font(Police.texte(14, gras: true)).foregroundStyle(Color.primary)
                    if !aliment.remarques.isEmpty {
                        Text(aliment.remarques).font(Police.texte(13)).foregroundStyle(.secondary).padding(.top, 2)
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.white)
            .clipShape(RoundedRectangle(cornerRadius: Espacement.rayonCarte))
            .background(RoundedRectangle(cornerRadius: Espacement.rayonCarte).fill(Color.white)
                .shadow(color: .black.opacity(0.12), radius: 3, y: 1))
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 6).padding(.vertical, Espacement.xs)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(aliment.nom), \(aliment.statut.libelle), \(aliment.categorie.libelle)")
        .accessibilityValue(estDeplie ? "Portion limite : \(aliment.portion). \(aliment.remarques)" : "")
        .accessibilityHint(estDeplie ? "Replier" : "Déplier")
    }
}

private extension StatutFodmap {
    /// Tons pastel deja valides (calendrier) : `day_good`, `day_medium`, `day_bad`.
    var couleur: Color {
        switch self {
        case .pauvre: Color(hex: 0xC8E6C9)
        case .modere: Color.jourMoyen
        case .riche: Color(hex: 0xF5C2C2)
        }
    }
}
