import SwiftUI

/// Onglet Mon compte (utilisatrice connectee) : l'adresse, le type d'acces et la deconnexion.
/// Suppression du compte, documents legaux et paiement ne sont pas encore construits.
struct CompteView: View {
    let compte: CompteUtilisateur
    /// Source des reglages de cycle pour l'ecran « Mes preferences » ; `nil` : la ligne n'est pas proposee.
    var reglages: ReglagesCycleSource?
    var deconnecter: () -> Void = {}

    var body: some View {
        ScrollView {
            VStack(spacing: Espacement.l) {
                Text("Mon compte").font(Police.titre(40)).padding(.top, 20).accessibilityAddTraits(.isHeader)
                CarteSection(titre: "Compte") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(compte.email).font(Police.texte(16))
                        Text(statut).font(Police.texte(15)).foregroundStyle(.secondary)
                    }
                }
                if let reglages {
                    NavigationLink { ReglagesCycleEcran(source: reglages) } label: {
                        HStack {
                            Text("Mes préférences").font(Police.texte(16, gras: true)).foregroundStyle(.primary)
                            Spacer()
                            Image(systemName: "chevron.right").foregroundStyle(.secondary).accessibilityHidden(true)
                        }
                        .padding(16).frame(minHeight: 48)
                        .background(RoundedRectangle(cornerRadius: Espacement.rayonCarte).fill(Color.white)
                            .shadow(color: .black.opacity(0.1), radius: 3, y: 1))
                    }
                    .buttonStyle(.plain)
                }
                Bouton(titre: "Se déconnecter", style: .action, pleineLargeur: true, action: deconnecter)
            }
            .padding(Espacement.l)
        }
        .fondAppli()
    }

    private var statut: String {
        if compte.aVie { return "Accès premium à vie" }
        return compte.aAccesContenu ? "Accès premium actif" : "Accès gratuit"
    }
}
