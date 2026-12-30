import SwiftUI

/// Onglet « Mesures » (`fragment_measures`, Android) : six champs decimaux facultatifs.
struct OngletMesures: View {
    @Binding var mesures: MesuresCorporelles
    @State private var textes: [String]

    init(mesures: Binding<MesuresCorporelles>) {
        _mesures = mesures
        let m = mesures.wrappedValue
        _textes = State(initialValue: [m.poidsKg, m.tailleCm, m.hanchesCm, m.cuissesCm, m.poitrineCm, m.brasCm].map(FormatsSaisie.texteDecimal))
    }

    private let titres = ["Poids (kg)", "Tour de taille (cm)", "Tour de hanches (cm)", "Tour de cuisses (cm)", "Tour de poitrine (cm)", "Tour de bras (cm)"]

    var body: some View {
        VStack(alignment: .leading, spacing: Espacement.m) {
            Text("Mes mesures").font(Police.texte(20, gras: true, relativeTo: .title3)).accessibilityAddTraits(.isHeader)
            Text("Le poids n'est pas l'indicateur principal : les tours (taille, hanches) reflètent mieux tes évolutions.")
                .font(Police.texte(14, relativeTo: .footnote)).foregroundStyle(.secondary)
            ForEach(titres.indices, id: \.self) { i in
                ChampTexte(titre: titres[i], texte: Binding(get: { textes[i].isEmpty ? nil : textes[i] }, set: { saisir($0 ?? "", i) }), clavier: .decimalPad)
            }
        }
    }

    private func saisir(_ texte: String, _ i: Int) {
        textes[i] = texte
        let v = FormatsSaisie.decimal(texte)
        switch i {
        case 0: mesures.poidsKg = v
        case 1: mesures.tailleCm = v
        case 2: mesures.hanchesCm = v
        case 3: mesures.cuissesCm = v
        case 4: mesures.poitrineCm = v
        default: mesures.brasCm = v
        }
    }
}
