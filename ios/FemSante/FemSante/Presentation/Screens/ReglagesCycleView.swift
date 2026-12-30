import SwiftUI

/// « Mes préférences » (`activity_preferences`, Android) : profil de cycle et durées moyennes.
struct ReglagesCycleView: View {
    @Bindable var viewModel: ReglagesCycleViewModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: Espacement.l) {
                Text("Mes préférences").font(Police.titre(32)).accessibilityAddTraits(.isHeader)
                CarteSection(titre: "Mon cycle") {
                    VStack(alignment: .leading, spacing: Espacement.m) {
                        Text("Pour adapter le suivi à ta situation. Tu pourras le modifier plus tard.")
                            .font(Police.texte(15)).foregroundStyle(.secondary)
                        VStack(spacing: 0) {
                            ForEach(ProfilCycle.allCases, id: \.self) { ligneProfil($0) }
                        }
                        selecteur("Durée moyenne du cycle (jours)", valeur: $viewModel.longueurCycle, bornes: ReglagesCycle.longueursCycleAutorisees)
                        selecteur("Durée des règles (jours)", valeur: $viewModel.longueurRegles, bornes: ReglagesCycle.longueursReglesAutorisees)
                    }
                }
                Bouton(titre: "Enregistrer", style: .action, pleineLargeur: true) { viewModel.enregistrer() }
            }
            .padding(.horizontal, Espacement.l)
            .padding(.bottom, Espacement.l)
        }
        .fondAppli()
        .navigationBarTitleDisplayMode(.inline)
        .overlay(alignment: .bottom) {
            if viewModel.enregistre {
                Text("Préférences enregistrées")
                    .font(Police.texte(15, gras: true))
                    .padding(.horizontal, 20).padding(.vertical, 12)
                    .background(Capsule().fill(Color.texteListe))
                    .foregroundStyle(.white)
                    .padding(.bottom, 24)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .accessibilityAddTraits(.isStaticText)
            }
        }
        .animation(.snappy, value: viewModel.enregistre)
        .sensoryFeedback(.success, trigger: viewModel.enregistre)
    }

    private func ligneProfil(_ profil: ProfilCycle) -> some View {
        Button { viewModel.profil = profil } label: {
            HStack(spacing: Espacement.m) {
                Image(systemName: viewModel.profil == profil ? "largecircle.fill.circle" : "circle")
                    .foregroundStyle(viewModel.profil == profil ? Color.bleuApp : .secondary)
                Text(profil.libelle).font(Police.texte(16)).foregroundStyle(.primary)
                Spacer()
            }
            .frame(minHeight: 48) // cible tactile
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(viewModel.profil == profil ? .isSelected : [])
    }

    private func selecteur(_ titre: String, valeur: Binding<Int>, bornes: ClosedRange<Int>) -> some View {
        HStack {
            Text(titre).font(Police.texte(16))
            Spacer()
            Picker(titre, selection: valeur) {
                ForEach(Array(bornes), id: \.self) { Text("\($0)").tag($0) }
            }
            .pickerStyle(.menu)
            .tint(Color.bleuApp)
            .labelsHidden()
            .frame(minHeight: 48)
        }
        .accessibilityElement(children: .combine)
    }
}
