import SwiftUI
import Shared

/// Onglet « Mode de vie » (`fragment_context`, Android) : activite, medicaments, notes sur l'alimentation.
struct OngletModeDeVie: View {
    @Binding var brouillon: BrouillonJournee

    var body: some View {
        let c = brouillon.contexte
        let activite = c.activite ?? .repos
        VStack(alignment: .leading, spacing: Espacement.m) {
            TitreChamp("Activité physique")
            DispositionFlux(espacement: 8) {
                ForEach(PhysicalActivity.entries, id: \.name) { choix in
                    // Un choix est obligatoire : retoucher la puce active ne fait rien.
                    PuceFiltre(titre: choix.libelleSaisie, active: activite.name == choix.name) { mettreAJour(activite: choix) }
                }
            }
            if activite.name != PhysicalActivity.repos.name {
                ChampTexte(titre: "Précision (nombre de pas, sport pratiqué...)", texte: lier(\.detailActivite) { mettreAJour(detail: $0) })
            }
            Toggle("Prise de médicaments", isOn: Binding(get: { c.medicamentPris }, set: { mettreAJour(medicamentPris: $0) }))
                .font(Police.texte(16, gras: true, relativeTo: .headline)).tint(Color.bleuApp)
                .padding(.top, Espacement.s)
            if c.medicamentPris {
                ChampTexte(titre: "Liste des médicaments", texte: lier(\.medicaments) { mettreAJour(medicaments: $0) })
            }
            TitreChamp("Notes sur l'alimentation").padding(.top, Espacement.s)
            ChampTexte(titre: "Matin", texte: lier(\.repasMatin) { mettreAJour(matin: $0) }, lignesMin: 2)
            ChampTexte(titre: "Midi", texte: lier(\.repasMidi) { mettreAJour(midi: $0) }, lignesMin: 2)
            ChampTexte(titre: "Soir", texte: lier(\.repasSoir) { mettreAJour(soir: $0) }, lignesMin: 2)
        }
    }

    private func lier(_ chemin: KeyPath<EtatContexte, String?>, _ ecrire: @escaping (String?) -> Void) -> Binding<String?> {
        Binding(get: { brouillon.contexte[keyPath: chemin] }, set: ecrire)
    }

    /// Toutes les modifications passent par la regle du brouillon (au repos, la precision est effacee).
    private func mettreAJour(activite: PhysicalActivity? = nil, detail: String?? = nil, medicamentPris: Bool? = nil, medicaments: String?? = nil,
                             matin: String?? = nil, midi: String?? = nil, soir: String?? = nil) {
        let c = brouillon.contexte
        brouillon.definirContexte(activite: activite ?? c.activite ?? .repos, detail: detail ?? c.detailActivite,
                                  medicamentPris: medicamentPris ?? c.medicamentPris, medicaments: medicaments ?? c.medicaments,
                                  repasMatin: matin ?? c.repasMatin, repasMidi: midi ?? c.repasMidi, repasSoir: soir ?? c.repasSoir)
    }
}
