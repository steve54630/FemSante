import SwiftUI
import Shared

/// Onglet « Moral & sommeil » (`fragment_psychological_state`, Android) : qualite du jour, causes, sommeil, fatigue, gratitude.
struct OngletMoral: View {
    @Binding var brouillon: BrouillonJournee
    @State private var heureEnCours: ChoixHeure?

    private enum ChoixHeure: Identifiable { case coucher, lever; var id: Self { self } }

    var body: some View {
        let p = brouillon.psychologique
        let g = brouillon.general
        VStack(alignment: .leading, spacing: Espacement.m) {
            TitreChamp("Qualité de la journée")
            DispositionFlux(espacement: 8) {
                ForEach(DayQuality.entries, id: \.name) { choix in
                    PuceFiltre(titre: choix.libelleSaisie, active: p.humeur.name == choix.name) {
                        brouillon.definirMoral(humeur: choix, causes: p.causes, autres: p.autres)
                    }
                }
            }
            // Journee bonne : les causes de difficulte n'ont pas lieu d'etre.
            if p.humeur.name != DayQuality.bonne.name {
                TitreChamp("Quelles sont les causes ?").padding(.top, Espacement.s)
                DispositionFlux(espacement: 8) {
                    ForEach(DifficultyCause.entries, id: \.name) { cause in
                        PuceFiltre(titre: cause.libelleSaisie, active: p.causes.contains { $0.name == cause.name }) { basculer(cause) }
                    }
                }
                if p.causes.contains(where: { $0.name == DifficultyCause.autre.name }) {
                    ChampTexte(titre: "Autres précisions…", texte: Binding(get: { p.autres }, set: { brouillon.definirMoral(humeur: p.humeur, causes: p.causes, autres: $0) }))
                }
            }

            TitreChamp("Sommeil").padding(.top, Espacement.m)
            HStack(spacing: Espacement.m) {
                boutonHeure(g.coucherMinutes.map { "Coucher : \(FormatsSaisie.heure($0))" } ?? "Coucher", .coucher)
                boutonHeure(g.leverMinutes.map { "Réveil : \(FormatsSaisie.heure($0))" } ?? "Réveil", .lever)
            }
            Text(dureeTexte(g)).font(Police.texte(14, relativeTo: .footnote)).foregroundStyle(.secondary)

            TitreChamp("Fatigue").padding(.top, Espacement.m)
            Toggle("Ressens-tu de la fatigue aujourd'hui ?", isOn: Binding(get: { g.estFatiguee }, set: { brouillon.definirFatigue($0) }))
                .font(Police.texte(16, relativeTo: .body)).tint(Color.bleuApp)

            TitreChamp("Gratitude").padding(.top, Espacement.m)
            Text("Note un moment positif de ta journée.").font(Police.texte(14, relativeTo: .footnote)).foregroundStyle(.secondary)
            ChampTexte(titre: "Le positif du jour", texte: Binding(get: { p.gratitude }, set: { brouillon.definirGratitude($0) }), lignesMin: 2)
        }
        .sheet(item: $heureEnCours) { choix in
            SelecteurHeure(titre: choix == .coucher ? "Heure de coucher" : "Heure de réveil",
                           minutes: (choix == .coucher ? g.coucherMinutes : g.leverMinutes) ?? (choix == .coucher ? 23 * 60 : 7 * 60)) { m in
                if choix == .coucher { brouillon.definirSommeil(coucherMinutes: m, leverMinutes: g.leverMinutes) }
                else { brouillon.definirSommeil(coucherMinutes: g.coucherMinutes, leverMinutes: m) }
            }
            .presentationDetents([.height(380)])
        }
    }

    private func basculer(_ cause: DifficultyCause) {
        let p = brouillon.psychologique
        var causes = p.causes
        if let i = causes.firstIndex(where: { $0.name == cause.name }) { causes.remove(at: i) } else { causes.append(cause) }
        brouillon.definirMoral(humeur: p.humeur, causes: causes, autres: p.autres)
    }

    private func dureeTexte(_ g: EtatGeneral) -> String {
        guard let c = g.coucherMinutes, let l = g.leverMinutes else { return "Renseigne le coucher et le réveil pour la durée." }
        return "Durée de sommeil : \(FormatsSaisie.duree(coucher: c, lever: l))"
    }

    private func boutonHeure(_ titre: String, _ choix: ChoixHeure) -> some View {
        Button { heureEnCours = choix } label: {
            Text(titre).font(Police.texte(16, gras: true)).frame(maxWidth: .infinity, minHeight: 48)
                .overlay(Capsule().stroke(Color.jauneApp, lineWidth: 1.5))
        }
        .foregroundStyle(Color.black) // contour jaune (`OutlinedButton`, colorPrimary), texte noir pour rester lisible
    }
}

/// Roue d'heures sur 24 h (`MaterialTimePicker`, `CLOCK_24H`, Android).
private struct SelecteurHeure: View {
    let titre: String
    let valider: (Int) -> Void
    @State private var date: Date
    @Environment(\.dismiss) private var dismiss

    init(titre: String, minutes: Int, valider: @escaping (Int) -> Void) {
        self.titre = titre; self.valider = valider
        _date = State(initialValue: Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: Date()) ?? Date())
    }

    var body: some View {
        VStack(spacing: Espacement.m) {
            Text(titre).font(Police.texte(18, gras: true, relativeTo: .headline))
            DatePicker("", selection: $date, displayedComponents: .hourAndMinute)
                .datePickerStyle(.wheel).labelsHidden()
                .environment(\.locale, Locale(identifier: "fr_FR"))
            HStack {
                Button("Annuler") { dismiss() }
                Spacer()
                Button("OK") {
                    let c = Calendar.current.dateComponents([.hour, .minute], from: date)
                    valider((c.hour ?? 0) * 60 + (c.minute ?? 0)); dismiss()
                }.fontWeight(.bold)
            }
            .font(Police.texte(17)).padding(.horizontal, Espacement.l)
        }
        .padding(.top, Espacement.l)
    }
}
