import SwiftUI

/// Ecran de connexion (`fragment_login.xml`), plein ecran **sans barre d'onglets** : comme sur
/// Android (`LoginActivity`), on n'est pas encore dans l'appli. Inscription, mot de passe oublie et
/// documents legaux ne sont pas encore construits.
struct ConnexionView: View {
    @Bindable var viewModel: ConnexionViewModel

    var body: some View {
        ScrollView {
            VStack(spacing: Espacement.l) {
                Text("Connexion").font(Police.titre(52)).multilineTextAlignment(.center)
                    .padding(.top, 60).accessibilityAddTraits(.isHeader)

                champ { TextField("Saisissez votre e-mail", text: $viewModel.email)
                    .textContentType(.emailAddress).keyboardType(.emailAddress)
                    .textInputAutocapitalization(.never).autocorrectionDisabled() }
                champ { SecureField("Saisissez votre mot de passe", text: $viewModel.motDePasse)
                    .textContentType(.password) }

                if let erreur = viewModel.erreur {
                    Text(erreur).font(Police.texte(14)).foregroundStyle(.red)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

                if viewModel.enCours {
                    ProgressView().frame(minHeight: 48)
                } else {
                    Bouton(titre: "Connexion", style: .principal, pleineLargeur: true) {
                        Task { await viewModel.seConnecter() }
                    }
                }
            }
            .padding(Espacement.l)
        }
        .scrollDismissesKeyboard(.interactively)
        .fondAppli()
    }

    private func champ<Contenu: View>(@ViewBuilder _ contenu: () -> Contenu) -> some View {
        contenu().font(Police.texte(16)).padding(Espacement.m)
            .background(RoundedRectangle(cornerRadius: Espacement.rayonCarte).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: Espacement.rayonCarte).stroke(Color.gray.opacity(0.4), lineWidth: 1))
    }
}
