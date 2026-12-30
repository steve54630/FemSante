import SwiftUI
import Charts

/// « Mon evolution » (`activity_measure_trend`, Android) : une puce par mesure, puis le resume et la courbe.
struct EvolutionMesuresView: View {
    @Bindable var viewModel: EvolutionMesuresViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Espacement.m) {
                Text("Mon évolution").font(Police.titre(32)).minimumScaleFactor(0.7).accessibilityAddTraits(.isHeader)
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(MetriqueMesure.allCases, id: \.self) { m in
                            // Un choix est obligatoire : retoucher la puce active ne fait rien.
                            PuceFiltre(titre: m.libelle, active: viewModel.metrique == m) { viewModel.metrique = m }
                        }
                    }
                    .padding(.vertical, 2)
                }
                CarteSection(titre: "Évolution") {
                    VStack(alignment: .leading, spacing: Espacement.m) {
                        Text(viewModel.resume).font(Police.texte(15, gras: true))
                        courbe
                    }
                }
            }
            .padding(.horizontal, Espacement.l)
            .padding(.bottom, Espacement.l)
        }
        .fondAppli()
        .toolbar(.hidden, for: .tabBar) // ecran a part, comme l'activite Android
        .onAppear { viewModel.charger() }
    }

    @ViewBuilder
    private var courbe: some View {
        let serie = viewModel.serie
        if serie.isEmpty {
            Text(EvolutionMesures.texteVide).font(Police.texte(15)).foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, minHeight: 200)
        } else {
            let valeurs = serie.map(\.valeur)
            // Serie plate : on aere l'echelle, comme Android.
            let (bas, haut) = (valeurs.min()! == valeurs.max()! ? valeurs.min()! - 1 : valeurs.min()!,
                               valeurs.min()! == valeurs.max()! ? valeurs.max()! + 1 : valeurs.max()!)
            Chart {
                ForEach(Array(serie.enumerated()), id: \.offset) { i, p in
                    if serie.count > 1 { LineMark(x: .value("Jour", i), y: .value(viewModel.metrique.libelle, p.valeur)).interpolationMethod(.linear) }
                    PointMark(x: .value("Jour", i), y: .value(viewModel.metrique.libelle, p.valeur))
                }
                .foregroundStyle(Color.bleuApp)
            }
            .chartXScale(domain: serie.count == 1 ? -1...1 : -0.25...(Double(serie.count - 1) + 0.25))
            .chartYScale(domain: bas...haut)
            // Axe de valeurs : seulement le minimum et le maximum (grille a ces deux niveaux), dates aux extremites.
            .chartYAxis {
                AxisMarks(position: .leading, values: [bas, haut]) { v in
                    AxisGridLine().foregroundStyle(Color(hex: 0xE3DCCF))
                    AxisValueLabel { if let d = v.as(Double.self) { Text(EvolutionMesures.nombre(d)) } }
                }
            }
            .chartXAxis {
                AxisMarks(values: serie.count == 1 ? [0] : [0, serie.count - 1]) { v in
                    AxisValueLabel(anchor: v.as(Int.self) == 0 ? .topLeading : .topTrailing) {
                        if let i = v.as(Int.self) { Text(serie[min(max(i, 0), serie.count - 1)].etiquette) }
                    }
                }
            }
            .frame(height: 220)
            .accessibilityElement()
            .accessibilityLabel("Courbe : \(viewModel.resume)")
        }
    }
}
