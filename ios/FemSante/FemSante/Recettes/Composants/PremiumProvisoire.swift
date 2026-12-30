import SwiftUI

/// Provisoire : l'ecran d'abonnement (`PremiumUpsellActivity`) n'existe pas encore sur iOS.
struct PremiumProvisoire: View {
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "lock.fill").font(.largeTitle).foregroundStyle(Color.orangeApp)
            Text("Contenu premium").font(Police.titre(32))
            Text("L'écran d'abonnement arrive bientôt.").font(Police.texte(16)).foregroundStyle(.secondary)
        }
        .padding(32)
        .presentationDetents([.medium])
    }
}
