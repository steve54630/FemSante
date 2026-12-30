import SwiftUI
import Shared

private struct ZoneChoisie: Identifiable { let zone: PainZone; var id: String { zone.name } }

/// Onglet « Corps & douleur » (`fragment_symptom`, Android) : carte du corps, nausees, transit, autres observations.
struct OngletCorps: View {
    @Binding var brouillon: BrouillonJournee
    @State private var dos = false
    @State private var choisie: ZoneChoisie?

    private static let intensiteParDefaut = 5

    init(brouillon: Binding<BrouillonJournee>) {
        _brouillon = brouillon
        #if DEBUG
        // `-zoneOuverte BASSIN` / `-faceDos YES` : ouvre la feuille d'intensite / le dos (captures d'ecran).
        if let nom = UserDefaults.standard.string(forKey: "zoneOuverte"), let zone = PainZone.depuis(nom: nom) { _choisie = State(initialValue: ZoneChoisie(zone: zone)) }
        if UserDefaults.standard.bool(forKey: "faceDos") { _dos = State(initialValue: true) }
        #endif
    }

    var body: some View {
        let s = brouillon.symptomes
        VStack(alignment: .leading, spacing: Espacement.m) {
            TitreChamp("Où as-tu mal aujourd'hui ?")
            Picker("Côté", selection: $dos) {
                Text("Face").tag(false)
                Text("Dos").tag(true)
            }
            .pickerStyle(.segmented)
            .onChange(of: dos) { _, _ in choisie = nil } // changer de côté retire la sélection, comme Android
            CarteCorpsView(douleurs: s.douleurParZone, dos: dos, zoneSelectionnee: choisie?.zone, onToucher: toucher)
            Text("Touche une zone, puis règle l'intensité. Une zone non touchée = aucune douleur.")
                .font(Police.texte(12, relativeTo: .caption)).foregroundStyle(.secondary)

            Toggle("Nausées", isOn: Binding(get: { s.nausees }, set: { majExtras(nausees: $0) }))
                .font(Police.texte(16, gras: true, relativeTo: .headline)).tint(Color.bleuApp)

            TitreChamp("Transit")
            DispositionFlux(espacement: 8) {
                PuceFiltre(titre: "Constipation", active: s.constipation) { majExtras(constipation: !s.constipation, diarrhee: false) }
                PuceFiltre(titre: "Diarrhée", active: s.diarrhee) { majExtras(constipation: false, diarrhee: !s.diarrhee) }
            }
            let options = TypeBristol.types(constipation: s.constipation, diarrhee: s.diarrhee)
            if !options.isEmpty { choixBristol(options, actuel: s.bristol) }

            TitreChamp("Autres observations").padding(.top, Espacement.s)
            ChampTexte(titre: "Décrivez d'autres symptômes…", texte: Binding(get: { s.autres }, set: { majExtras(notes: .some($0)) }), lignesMin: 4)
        }
        .sheet(item: $choisie) { c in
            FeuilleIntensite(zone: c.zone,
                             niveau: Binding(get: { brouillon.intensite(de: c.zone) }, set: { brouillon.definirIntensite(zone: c.zone, niveau: $0) }),
                             onRetirer: { brouillon.definirIntensite(zone: c.zone, niveau: 0); choisie = nil },
                             onValider: { choisie = nil })
                .presentationDetents([.height(250)])
                .presentationBackgroundInteraction(.enabled)
        }
    }

    /// Toucher une zone : elle prend l'intensité 5 si elle n'en avait pas, et la feuille s'ouvre (`showIntensitySheet`).
    private func toucher(_ zone: PainZone) {
        if !(1...10).contains(brouillon.intensite(de: zone)) { brouillon.definirIntensite(zone: zone, niveau: Self.intensiteParDefaut) }
        choisie = ZoneChoisie(zone: zone)
    }

    private func choixBristol(_ options: [TypeBristol], actuel: TypeBristol) -> some View {
        Menu {
            Button("Non précisé") { majExtras(bristol: .nonRenseigne) }
            ForEach(options, id: \.self) { type in
                Button(type.libelle ?? "") { majExtras(bristol: type) }
            }
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Type de selles").font(Police.texte(12, relativeTo: .caption)).foregroundStyle(.secondary)
                    Text(options.contains(actuel) ? (actuel.libelle ?? "") : "Non précisé").font(Police.texte(16)).foregroundStyle(.primary)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                Image(systemName: "chevron.down").foregroundStyle(.secondary)
            }
            .padding(12)
            .frame(minHeight: 48)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color(hex: 0x9E9E9E), lineWidth: 1))
        }
        .accessibilityLabel("Type de selles")
    }

    /// Toutes les modifications passent par la règle du brouillon (constipation et diarrhée s'excluent, Bristol cohérent).
    private func majExtras(nausees: Bool? = nil, constipation: Bool? = nil, diarrhee: Bool? = nil, bristol: TypeBristol? = nil, notes: String?? = nil) {
        let s = brouillon.symptomes
        brouillon.definirExtrasSymptomes(nausees: nausees ?? s.nausees, constipation: constipation ?? s.constipation,
                                         diarrhee: diarrhee ?? s.diarrhee, bristol: bristol ?? s.bristol, notes: notes ?? s.autres)
    }
}
