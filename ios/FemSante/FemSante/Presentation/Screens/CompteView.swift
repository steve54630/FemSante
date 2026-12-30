import SwiftUI

/// Onglet Mon compte. Deconnectee : formulaire de connexion (`fragment_login.xml`). Connectee :
/// l'adresse, le type d'acces et la deconnexion. Inscription, mot de passe oublie, documents legaux,
/// suppression du compte et paiement ne sont pas encore construits.
struct CompteView: View {
    @Bindable var viewModel: ConnexionViewModel
    let compte: CompteUtilisateur?
    var deconnecter: () -> Void = {}

    var body: some View {
        ScrollView {
            VStack(spacing: Espacement.l) {
                if let compte { connecte(compte) } else { formulaire }
            }
            .padding(Espacement.l)
        }
        .scrollDismissesKeyboard(.interactively)
        .fondAppli()
    }

    private var formulaire: some View {
        VStack(spacing: Espacement.l) {
            Text("Connexion").font(Police.titre(52)).multilineTextAlignment(.center)
                .padding(.top, 20).accessibilityAddTraits(.isHeader)

            champ { TextField("Saisissez votre e-mail", text: $viewModel.email)
                .textContentType(.emailAddress).keyboardType(.emailAddress)
                .textInputAutocapitalization(.never).autocorrectionDisabled() }
            champ { SecureField("Saisissez votre mot de passe", text: $viewModel.motDePasse)
                .textContentType(.password) }

            if let erreur = viewModel.erreur {
                Text(erreur).font(Police.texte(14)).foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .accessibilityAddTraits(.isStaticText)
            }

            if viewModel.enCours {
                ProgressView().frame(minHeight: 48)
            } else {
                Bouton(titre: "Connexion", style: .principal, pleineLargeur: true) {
                    Task { await viewModel.seConnecter() }
                }
            }
        }
    }

    private func connecte(_ compte: CompteUtilisateur) -> some View {
        VStack(spacing: Espacement.l) {
            Text("Mon compte").font(Police.titre(40)).padding(.top, 20).accessibilityAddTraits(.isHeader)
            CarteSection(titre: "Compte") {
                VStack(alignment: .leading, spacing: 8) {
                    Text(compte.email).font(Police.texte(16))
                    Text(statut(compte)).font(Police.texte(15)).foregroundStyle(.secondary)
                }
            }
            Bouton(titre: "Se déconnecter", style: .action, pleineLargeur: true, action: deconnecter)
        }
    }

    private func statut(_ compte: CompteUtilisateur) -> String {
        if compte.aVie { return "Accès premium à vie" }
        return compte.aAccesContenu ? "Accès premium actif" : "Accès gratuit"
    }

    private func champ<Contenu: View>(@ViewBuilder _ contenu: () -> Contenu) -> some View {
        contenu().font(Police.texte(16)).padding(Espacement.m)
            .background(RoundedRectangle(cornerRadius: Espacement.rayonCarte).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: Espacement.rayonCarte).stroke(Color.gray.opacity(0.4), lineWidth: 1))
    }
}
